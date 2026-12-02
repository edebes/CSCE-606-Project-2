# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_11_28_200417) do
  create_table "choices", force: :cascade do |t|
    t.text "body"
    t.boolean "correct"
    t.text "feedback"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "question_id", null: false
    t.index ["question_id"], name: "index_choices_on_question_id"
  end

  create_table "course_memberships", force: :cascade do |t|
    t.integer "course_id", null: false
    t.integer "user_id", null: false
    t.string "role", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["course_id", "user_id"], name: "index_course_memberships_on_course_id_and_user_id", unique: true
    t.index ["course_id"], name: "index_course_memberships_on_course_id"
    t.index ["user_id"], name: "index_course_memberships_on_user_id"
  end

  create_table "courses", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "owner_id", null: false
    t.string "code", null: false
    t.index ["code"], name: "index_courses_on_code", unique: true
    t.index ["owner_id"], name: "index_courses_on_owner_id"
  end

  create_table "courses_question_sets", id: false, force: :cascade do |t|
    t.integer "course_id", null: false
    t.integer "question_set_id", null: false
    t.index ["course_id", "question_set_id"], name: "index_courses_question_sets_on_course_id_and_question_set_id", unique: true
    t.index ["question_set_id", "course_id"], name: "index_courses_question_sets_on_question_set_id_and_course_id"
  end

  create_table "feedbacks", force: :cascade do |t|
    t.text "content"
    t.integer "to_user_id"
    t.integer "from_user_id"
    t.integer "question_id"
    t.integer "session_id"
    t.datetime "delivered"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["from_user_id"], name: "index_feedbacks_on_from_user_id"
    t.index ["question_id"], name: "index_feedbacks_on_question_id"
    t.index ["session_id"], name: "index_feedbacks_on_session_id"
    t.index ["to_user_id"], name: "index_feedbacks_on_to_user_id"
  end

  create_table "question_sets", force: :cascade do |t|
    t.string "title"
    t.integer "owner_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["owner_id"], name: "index_question_sets_on_owner_id"
  end

  create_table "questions", force: :cascade do |t|
    t.integer "number"
    t.text "body"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "question_set_id", null: false
    t.index ["question_set_id"], name: "index_questions_on_question_set_id"
  end

  create_table "responses", force: :cascade do |t|
    t.integer "session_id", null: false
    t.integer "user_id", null: false
    t.integer "question_id", null: false
    t.integer "choice_id", null: false
    t.boolean "correct"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["choice_id"], name: "index_responses_on_choice_id"
    t.index ["question_id"], name: "index_responses_on_question_id"
    t.index ["session_id", "user_id"], name: "index_responses_on_session_id_and_user_id"
  end

  create_table "session_participants", id: false, force: :cascade do |t|
    t.integer "session_id", null: false
    t.integer "user_id", null: false
    t.index ["session_id", "user_id"], name: "index_session_participants_on_session_id_and_user_id", unique: true
    t.index ["user_id"], name: "index_session_participants_on_user_id"
  end

  create_table "sessions", force: :cascade do |t|
    t.integer "question_set_id", null: false
    t.integer "host_id", null: false
    t.string "code", null: false
    t.string "status", default: "active", null: false
    t.json "summary", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "course_id"
    t.index ["code"], name: "index_sessions_on_code", unique: true
    t.index ["course_id"], name: "index_sessions_on_course_id"
    t.index ["host_id"], name: "index_sessions_on_host_id"
    t.index ["question_set_id"], name: "index_sessions_on_question_set_id"
    t.index ["status"], name: "index_sessions_on_status"
  end

  create_table "users", force: :cascade do |t|
    t.string "name", null: false
    t.string "email", null: false
    t.string "role", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "password_digest"
    t.index ["email"], name: "index_users_on_email", unique: true
  end

  add_foreign_key "choices", "questions"
  add_foreign_key "course_memberships", "courses"
  add_foreign_key "course_memberships", "users"
  add_foreign_key "courses", "users", column: "owner_id"
  add_foreign_key "courses_question_sets", "courses"
  add_foreign_key "courses_question_sets", "question_sets"
  add_foreign_key "feedbacks", "questions"
  add_foreign_key "feedbacks", "sessions"
  add_foreign_key "feedbacks", "users", column: "from_user_id"
  add_foreign_key "feedbacks", "users", column: "to_user_id"
  add_foreign_key "question_sets", "users", column: "owner_id"
  add_foreign_key "questions", "question_sets"
  add_foreign_key "responses", "choices"
  add_foreign_key "responses", "questions"
  add_foreign_key "responses", "sessions"
  add_foreign_key "responses", "users"
  add_foreign_key "session_participants", "sessions"
  add_foreign_key "session_participants", "users"
  add_foreign_key "sessions", "courses"
  add_foreign_key "sessions", "question_sets"
  add_foreign_key "sessions", "users", column: "host_id"
end
