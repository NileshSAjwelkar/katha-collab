module CharactersHelper
  def can_create_character?
    return false unless @story && current_user
    @story.user_participating?(current_user) && @story.open_for_participants?
  end
end
