require 'rails_helper'

RSpec.describe CoursesHelper, type: :helper do
  describe "#role_label" do
    it "writes TA in capitals" do
      expect(helper.role_label("ta")).to eq("TA")
    end

    it "capitalizes other roles" do
      expect(helper.role_label("student")).to eq("Student")
      expect(helper.role_label(:instructor)).to eq("Instructor")
    end
  end
end
