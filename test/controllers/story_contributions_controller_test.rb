require "test_helper"

class StoryContributionsControllerTest < ActionDispatch::IntegrationTest
  test "should get create" do
    get story_contributions_create_url
    assert_response :success
  end

  test "should get destroy" do
    get story_contributions_destroy_url
    assert_response :success
  end
end
