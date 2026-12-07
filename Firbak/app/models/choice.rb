class Choice < ApplicationRecord
  validates :body, presence: true
  validates :correct, inclusion: { in: [ true, false ] }

  belongs_to :question
  has_many :responses, dependent: :destroy

  # Method to get feedback for this answer choice
  def feedback_for_selection
    self.feedback
  end
end
