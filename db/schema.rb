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

ActiveRecord::Schema[8.1].define(version: 2026_03_21_133733) do
  create_table "active_admin_comments", force: :cascade do |t|
    t.integer "author_id"
    t.string "author_type"
    t.text "body"
    t.datetime "created_at", null: false
    t.string "namespace"
    t.integer "resource_id"
    t.string "resource_type"
    t.datetime "updated_at", null: false
    t.index ["author_type", "author_id"], name: "index_active_admin_comments_on_author"
    t.index ["namespace"], name: "index_active_admin_comments_on_namespace"
    t.index ["resource_type", "resource_id"], name: "index_active_admin_comments_on_resource"
  end

  create_table "admin_users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.datetime "remember_created_at"
    t.datetime "reset_password_sent_at"
    t.string "reset_password_token"
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_admin_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_admin_users_on_reset_password_token", unique: true
  end

  create_table "characters", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "creator_id", null: false
    t.text "description"
    t.string "name"
    t.integer "story_id", null: false
    t.datetime "updated_at", null: false
    t.index ["creator_id"], name: "index_characters_on_creator_id"
    t.index ["story_id"], name: "index_characters_on_story_id"
  end

  create_table "notifications", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "message"
    t.integer "notifiable_id", null: false
    t.string "notifiable_type", null: false
    t.string "notification_type"
    t.datetime "read_at"
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["notifiable_type", "notifiable_id"], name: "index_notifications_on_notifiable"
    t.index ["user_id"], name: "index_notifications_on_user_id"
  end

  create_table "participations", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "joined_at"
    t.integer "role"
    t.integer "story_id", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["story_id"], name: "index_participations_on_story_id"
    t.index ["user_id"], name: "index_participations_on_user_id"
  end

  create_table "stories", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "creator_id", null: false
    t.text "description"
    t.string "genre"
    t.integer "max_participants"
    t.text "opening_line"
    t.integer "session_duration"
    t.integer "session_duration_minutes"
    t.integer "status"
    t.string "theme"
    t.string "title"
    t.integer "turn_time_limit_minutes"
    t.datetime "updated_at", null: false
    t.index ["creator_id"], name: "index_stories_on_creator_id"
  end

  create_table "story_contributions", force: :cascade do |t|
    t.text "content"
    t.datetime "created_at", null: false
    t.integer "position"
    t.integer "story_id", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["story_id"], name: "index_story_contributions_on_story_id"
    t.index ["user_id"], name: "index_story_contributions_on_user_id"
  end

  create_table "story_sessions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "current_turn_id", null: false
    t.datetime "ended_at"
    t.integer "ended_by_id"
    t.datetime "expires_at"
    t.datetime "paused_at"
    t.datetime "started_at"
    t.integer "status"
    t.integer "story_id", null: false
    t.datetime "updated_at", null: false
    t.index ["current_turn_id"], name: "index_story_sessions_on_current_turn_id"
    t.index ["ended_by_id"], name: "index_story_sessions_on_ended_by_id"
    t.index ["story_id"], name: "index_story_sessions_on_story_id"
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.datetime "remember_created_at"
    t.datetime "reset_password_sent_at"
    t.string "reset_password_token"
    t.datetime "updated_at", null: false
    t.string "username", default: "", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["username"], name: "index_users_on_username", unique: true
  end

  add_foreign_key "characters", "stories"
  add_foreign_key "characters", "users", column: "creator_id"
  add_foreign_key "notifications", "users"
  add_foreign_key "participations", "stories"
  add_foreign_key "participations", "users"
  add_foreign_key "stories", "users", column: "creator_id"
  add_foreign_key "story_contributions", "stories"
  add_foreign_key "story_contributions", "users"
  add_foreign_key "story_sessions", "stories"
  add_foreign_key "story_sessions", "users", column: "current_turn_id"
  add_foreign_key "story_sessions", "users", column: "ended_by_id"
end
