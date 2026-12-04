When("I change {string}'s role in {string} to {string}") do |name, course_name, role|
  within("##{ActionView::RecordIdentifier.dom_id(Course.find_by!(name: course_name))} .roster") do
    row = find("tr", text: name)
    within(row) do
      select role, from: "Role for #{name}"
      click_button "Update role for #{name}"
    end
  end
end

Then("the role selector for {string} should offer {string}, {string}, and {string}") do |name, first_role, second_role, third_role|
  selector = find_field("Role for #{name}")
  expect(selector.all("option").map(&:text)).to contain_exactly(first_role, second_role, third_role)
end

Then("the role selector for {string} should not offer {string}") do |name, role|
  selector = find_field("Role for #{name}")
  expect(selector.all("option").map(&:text)).not_to include(role)
end

Then("I should not see a role selector") do
  expect(page).not_to have_css(".roster select")
end
