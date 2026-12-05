class Question < ApplicationRecord
  validates :body, presence: true
  validates :number, presence: true
  
  belongs_to :question_set
  has_many :responses, dependent: :destroy
  has_many :feedbacks, dependent: :destroy
  has_many :choices, dependent: :destroy, inverse_of: :question
  accepts_nested_attributes_for :choices, reject_if: ->(a) { a[:body].blank? }

  def add_choice(body:, correct:, feedback: nil)
    choices.create(body: body, correct: correct, feedback: feedback)
  end

  def remove_choice(choice)
    choices.destroy(choice)
  end

  def correct_choice
    choices.find_by(correct: true)
  end
end
