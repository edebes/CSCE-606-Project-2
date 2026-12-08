class User < ActiveRecord::Base
  # validations: false keeps existing User specs working; login still uses authenticate
  # when password_digest is present.
  has_secure_password validations: false

  # Account-wide role. Per-course roles (instructor/ta/student) live in CourseMembership.
  ROLES = %w[instructor ta student].freeze

  # #67: deleting a user also removes the sessions, question sets and answers that point to them.
  has_many :sessions, foreign_key: "host_id", dependent: :destroy
  has_many :question_sets, foreign_key: "owner_id", dependent: :destroy
  has_many :responses, dependent: :destroy
  # Sessions this user joined as a participant (session_participants join table).
  has_and_belongs_to_many :joined_sessions,
                          class_name: "Session",
                          join_table: "session_participants",
                          association_foreign_key: "session_id"
  has_many :course_memberships, dependent: :destroy
  has_many :courses, through: :course_memberships
  has_many :owned_courses, class_name: "Course", foreign_key: :owner_id,
                          inverse_of: :owner, dependent: :destroy


  # "John@TAMU.edu " and "john@tamu.edu" are the same account, for sign-up and login.
  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :name, presence: true
  validates :email, presence: true,
                    uniqueness: { case_sensitive: false },
                    format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :role, presence: true, inclusion: { in: ROLES }

  # #62: extra rules when someone signs up through the form
  # (save with `context: :registration`). Accounts made in seeds and tests skip these.

  validates :password, presence: true, length: { minimum: 8 }, confirmation: true, on: :registration
  validates :password_confirmation, presence: true, on: :registration

  def role?
    self.role
  end

  def can_manage_sets?
    self.role == "instructor"
  end

  def can_create_courses?
    self.role == "instructor"
  end

  # Uses the role in each course, not the account role, so a TA made instructor in a course counts here.
  def taught_courses
    courses.where(course_memberships: { role: "instructor" })
  end

  def can_give_live_feedback?
    self.role == "instructor" || self.role == "ta"
  end

  # Used when student's previous answer was incorrect (i.e., status is "Needs help").
  def struggling?(session)
    return false if session.ended?

    current_question = session.current_question_for(self)
    return false if current_question.nil?
    responses = session.responses.where(user_id: self.id, question_id: current_question.id)
    return false if responses.empty?

    responses.last.correct == false
  end
end
