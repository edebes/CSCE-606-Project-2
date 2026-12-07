class QuestionSet < ActiveRecord::Base
  validates :title, presence: true
  validates :owner, presence: true

  # Sessions go first: their responses point at this set's questions and choices.
  has_many :sessions, dependent: :destroy
  has_many :questions, dependent: :destroy
  has_and_belongs_to_many :courses
  belongs_to :owner, class_name: "User"
  accepts_nested_attributes_for :questions, reject_if: ->(a) { a[:body].blank? }

  # Checks if there's an active live session
  def live_session?
    sessions.where(status: "active").exists?
  end

  # Wrapper for Questions.create
  def add_question(question)
    questions.create(question)
  end

  # Wrapper for Questions.destroy
  def remove_question(question)
    questions.destroy(question)
  end
end
