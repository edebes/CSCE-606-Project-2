class Session < ApplicationRecord
  STATUSES = %w[active ended].freeze

  belongs_to :host, class_name: "User", foreign_key: :host_id
  belongs_to :question_set
  belongs_to :course, optional: true
  has_and_belongs_to_many :participants,
                          class_name: "User",
                          join_table: "session_participants",
                          association_foreign_key: "user_id"
  has_many :responses, dependent: :destroy
  has_many :feedbacks, dependent: :destroy

  validates :question_set_id, presence: true
  validates :host_id, presence: true
  validates :code, presence: true, uniqueness: true
  validates :status, presence: true, inclusion: { in: STATUSES }
  validate :question_set_must_be_in_course, if: :course

  # #26 / #27: instructor starts a live run of a question set with a fresh join code.
  def self.start(question_set_id:, host:, course: nil)
    create!(
      question_set_id: question_set_id,
      host: host,
      course: course,
      code: generate_unique_code,
      status: "active",
      summary: {}
    )
  end

  # Four-digit codes are easy to read aloud in class; retry until unused.
  def self.generate_unique_code
    loop do
      code = format("%04d", SecureRandom.random_number(10_000))
      break code unless exists?(code: code)
    end
  end

  def active?
    status == "active"
  end

  def ended?
    status == "ended"
  end

  # #10 / #27: ends the session and stores a summary snapshot.
  # After this, students can no longer submit answers (acceptance for #10).
  def end
    # Ending twice (e.g. a double click) returns the saved snapshot instead of rebuilding it.
    return session_summary if ended?

    update!(status: "ended", summary: build_summary)
    session_summary
  end

  # #27 / #29 / #31: adds a user when the code matches an active session.
  # Returns :ok, :invalid_code, or :ended for the join controller to flash.
  def join(user, submitted_code)
    return :ended if ended?
    return :invalid_code if submitted_code.blank? || submitted_code.to_s != code.to_s

    participants << user unless participants.include?(user)
    :ok
  end

  def send_live_feedback(student, content)
    return :ended if ended?
    return :not_participant unless participants.include?(student)
    return :not_recipient unless student.role == "student"
    return :blank if content.blank?

    {
      session_id: id,
      to_user_id: student.id,
      content: content,
      delivered: true
    }
  end

  def allow_resubmission(student, question_id)
    return false if ended?
    return false unless participants.include?(student)

    true
  end

  def session_summary
    summary.presence || { "answered" => 0, "most_missed" => [] }
  end

  # Stats derived from the stored summary snapshot, for history pages (#78).
  def summary_answered_count
    session_summary["answered"].to_i
  end

  def summary_participant_count
    session_summary["participant_count"].to_i
  end

  def summary_correct_count
    session_summary.fetch("questions", []).sum { |question| question["correct"].to_i }
  end

  # Whole-percent correct of first attempts, or nil when nobody answered.
  def summary_accuracy_percentage
    return nil if summary_answered_count.zero?

    (summary_correct_count * 100.0 / summary_answered_count).round
  end

  def summary_most_missed_question
    session_summary.fetch("most_missed", []).first
  end

  def ordered_questions
    question_set.questions.order(:number)
  end

  def student_participants
    if course
      course.students.where(id: participants.select(:id))
    else
      participants.where(role: "student")
    end
  end

  # A student moves on only after answering correctly; wrong answers keep them on the same question.
  def current_question_for(student)
    done = responses.where(user_id: student.id, correct: true).select(:question_id)
    ordered_questions.where.not(id: done).first
  end

  def submit_response(student, question, choice)
    return :ended if ended?
    return :not_participant unless participants.include?(student)
    return :not_student unless student.role == "student"
    return :invalid_question unless question_set.questions.include?(question)
    return :invalid_choice unless question.choices.include?(choice)

    response = Response.create!(
      session: self,
      user: student,
      question: question,
      choice: choice,
      correct: choice.correct
    )
    response
  end

  private

  # #32: counts each student's FIRST attempt per question, so getting it right
  # later doesn't hide what the class got wrong the first time.

  def build_summary
    first_attempts = responses.order(:created_at, :id)
                    .group_by { |response| [ response.user_id, response.question_id ] }
                    .values.map(&:first)
    by_question = first_attempts.group_by(&:question_id)

    questions = ordered_questions.includes(:choices).map do |question|
      question_responses = by_question.fetch(question.id, [])
      correct = question_responses.count(&:correct)

    {
      "question_id" => question.id,
        "number" => question.number,
        "body" => question.body,
        "answered" => question_responses.size,
        "correct" => correct,
        "missed" => question_responses.size - correct,
        "choices" => question.choices.sort_by(&:id).map do |choice|
          {
            "body" => choice.body,
            "correct" => choice.correct,
            "count" => question_responses.count { |response| response.choice_id == choice.id }
          }
        end
      }
    end

    # Most missed first; ties keep question order. Questions nobody answered are left out.
    most_missed = questions.select { |question| question["answered"].positive? }
                           .sort_by { |question| [ -question["missed"], question["number"].to_i ] }

    # Saved in sessions.summary (JSON) and read by the summary and history pages.
    {
      "answered" => first_attempts.size,
      "participant_count" => student_participants.count,
      "questions" => questions,
      "most_missed" => most_missed.map { |question| question.slice("question_id", "number", "body", "answered", "missed") }
    }
  end

  # Stops a session from being started in a course that doesn't use its question set.
  def question_set_must_be_in_course
    return if question_set.nil? || course.question_sets.include?(question_set)

    errors.add(:question_set, "is not part of this course")
  end
end
