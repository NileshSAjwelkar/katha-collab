import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="sidebar"
export default class extends Controller {
  static targets = ["sidebar", "overlay"]

  connect() {
    // Close sidebar when clicking outside on mobile
    this.boundHandleClickOutside = this.handleClickOutside.bind(this)
  }

  disconnect() {
    document.removeEventListener("click", this.boundHandleClickOutside)
  }

  toggle() {
    const sidebar = this.sidebarTarget
    const overlay = this.overlayTarget
    
    if (sidebar.classList.contains('-translate-x-full')) {
      // Show sidebar
      sidebar.classList.remove('-translate-x-full')
      overlay.classList.remove('hidden')
      document.addEventListener("click", this.boundHandleClickOutside)
    } else {
      // Hide sidebar
      this.hide()
    }
  }

  hide() {
    const sidebar = this.sidebarTarget
    const overlay = this.overlayTarget
    
    sidebar.classList.add('-translate-x-full')
    overlay.classList.add('hidden')
    document.removeEventListener("click", this.boundHandleClickOutside)
  }

  handleClickOutside(event) {
    const sidebar = this.sidebarTarget
    const toggleButton = document.querySelector('[data-action="click->sidebar#toggle"]')
    
    if (!sidebar.contains(event.target) && !toggleButton?.contains(event.target)) {
      this.hide()
    }
  }

  overlayClick() {
    this.hide()
  }
}