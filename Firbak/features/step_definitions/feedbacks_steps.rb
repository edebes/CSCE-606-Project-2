# Only members of a session's course can join it. Without a course_id
# column, each session gets its own course, owned by the host, with every
# user that exists so far enrolled in their own role.
Given('the following session exists:') do |table|
    table.hashes.each do |attrs|
        host = User.find(attrs['host_id'])
        question_set = QuestionSet.find(attrs['question_set_id'])
        course = if attrs['course_id'].present?
                   Course.find(attrs['course_id'])
                 else
                   Course.create_for(host, name: "Course for session #{attrs['code']}").tap do |c|
                     User.where.not(id: host.id).find_each { |user| c.add_member(user, user.role) }
                   end
                 end
        course.question_sets << question_set unless course.question_sets.include?(question_set)

        Session.create!(
          id: attrs['id'],
          question_set: question_set,
          host: host,
          course: course,
          code: attrs['code'],
          status: attrs['status'].presence || 'active',
          summary: {}
        )
    end
end

Given('the following question set exists:') do |table|
    table.hashes.each do |question_set|
        QuestionSet.create!(question_set)
    end
end

Given('the following questions exist:') do |table|
    table.hashes.each do |question|
        Question.create!(question)
    end
end

Given('the following choices exist:') do |table|
    table.hashes.each do |choice|
        Choice.create!(choice)
    end
end

Given('the following users exist:') do |table|
    table.hashes.each do |attrs|
        password = attrs['password'].presence || 'password123'
        User.create!(
          id: attrs['id'],
          name: attrs['name'],
          email: attrs['email'],
          role: attrs['role'].to_s.downcase,
          password: password,
          password_confirmation: password
        )
    end
end

Given('I am in session {int}') do |session_id|
    visit session_path(session_id)
end

When('I am on question {int}') do |question_id|
    visit question_path(question_id)
end

When('I am user {int}') do |user_id|
    visit user_path(user_id)
end

When('I select choice {string}') do |string|
    find(:xpath, "//input[@value='#{string}']").set(true)
end

Then('I should see {string}') do |string|
    expect(page).to have_content(string)
end

Then('I should not see {string}') do |string|
    expect(page).not_to have_content(string)
end