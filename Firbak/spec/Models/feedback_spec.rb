require 'rails_helper'

RSpec.describe Feedback, type: :model do
    it { is_expected.to belong_to(:to_user) }
    it { is_expected.to belong_to(:from_user) }
    it { is_expected.to belong_to(:session) }
    it { is_expected.to belong_to(:question) }
    it { is_expected.to validate_presence_of(:to_user) }
    it { is_expected.to validate_presence_of(:from_user) }
    it { is_expected.to validate_presence_of(:session) }
    it { is_expected.to validate_presence_of(:question) }
    it { is_expected.to validate_presence_of(:content) }
end
