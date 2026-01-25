import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { 
    storyId: Number, 
    chatUrl: String 
  }

  connect() {
    console.log("Session redirect controller connected for story", this.storyIdValue)
  }

  joinSession() {
    console.log("Joining session for story", this.storyIdValue, "at", this.chatUrlValue)
    
    // Use Turbo to navigate to the chat page
    if (this.chatUrlValue) {
      // Close the toast first
      this.element.remove()
      
      // Navigate to the chat page
      window.location.href = this.chatUrlValue
    } else {
      console.error("No chat URL provided for session redirect")
    }
  }
}