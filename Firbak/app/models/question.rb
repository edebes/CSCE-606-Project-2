class Question < ApplicationRecord
  validates :body, presence: true
  validates :number, presence: true

  belongs_to :question_set
  has_many :responses, dependent: :destroy
  has_many :feedbacks, dependent: :destroy
  has_many :choices, dependent: :destroy, inverse_of: :question
  accepts_nested_attributes_for :choices, reject_if: ->(a) { a[:body].blank? }

  # Wrapper for Choices.create
  def add_choice(body:, correct:, feedback: nil)
    choices.create(body: body, correct: correct, feedback: feedback)
  end

  # Wrapper for Choices.destroy
  def remove_choice(choice)
    choices.destroy(choice)
  end

  # Finds correct choice for this question
  def correct_choice
    choices.find_by(correct: true)
  end
end
