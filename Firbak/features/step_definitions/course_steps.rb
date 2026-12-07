# Steps for features/courses.feature (issue #63).
#
# Shared steps reused (do not redefine):
#   - "the following users exist:" and "I should see / not see {string}" from feedbacks_steps.rb
#   - "I log in as" from authentication_steps.rb

Given("the following course exists:") do |table|
  table.hashes.each do |attrs|
    owner = User.find_by!(email: attrs["owner_email"])
    course = Course.create_for(owner, name: attrs["name"], code: attrs["code"])
    raise course.errors.full_messages.to_sentence unless course.persisted?
  end
end

Given("{string} is a {string} in the course {string}") do |name, role, course_name|
  Course.find_by!(name: course_name).add_member(User.find_by!(name: name), role)
end

When("I go to the courses page") do
  visit courses_path
end

When("I visit the new course page") do
  visit new_course_path
end

When("I create a course named {string}") do |name|
  visit courses_path
  click_link "New course"
  fill_in "Course name", with: name
  click_button "Create course"
end

When("I join the course with code {string}") do |code|
  visit courses_path
  fill_in "Course code", with: code
  click_button "Join course"
end

Then("the roster for {string} should list {string} as {string}") do |course_name, name, role|
  course = Course.find_by!(name: course_name)
  within("##{ActionView::RecordIdentifier.dom_id(course)} .roster") do
    expect(find("tr", text: name)).to have_content(role)
  end
end

Then("I should not see a roster") do
  expect(page).not_to have_css(".roster")
end

Then("{string} should be a {string} in the course {string}") do |name, role, course_name|
  course = Course.find_by!(name: course_name)
  expect(course.role_of(User.find_by!(name: name))).to eq(role)
end
