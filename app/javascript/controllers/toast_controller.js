import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="toast"
export default class extends Controller {
  static targets = ["message"]
  static values = { 
    duration: { type: Number, default: 5000 },
    type: { type: String, default: "info" }
  }

  connect() {
    this.show()
  }

  show() {
    // Add the appropriate styling based on toast type
    this.element.classList.add(this.getTypeClasses())
    
    // Animate in
    this.element.classList.remove('translate-x-full', 'opacity-0')
    this.element.classList.add('translate-x-0', 'opacity-100')
    
    // Auto-hide after duration
    if (this.durationValue > 0) {
      this.timeoutId = setTimeout(() => {
        this.hide()
      }, this.durationValue)
    }
  }

  hide() {
    // Clear timeout if it exists
    if (this.timeoutId) {
      clearTimeout(this.timeoutId)
    }
    
    // Animate out
    this.element.classList.remove('translate-x-0', 'opacity-100')
    this.element.classList.add('translate-x-full', 'opacity-0')
    
    // Remove from DOM after animation
    setTimeout(() => {
      if (this.element && this.element.parentNode) {
        this.element.remove()
      }
    }, 300)
  }

  close() {
    this.hide()
  }

  getTypeClasses() {
    const typeClasses = {
      success: 'bg-green-500 border-green-600',
      error: 'bg-red-500 border-red-600', 
      warning: 'bg-yellow-500 border-yellow-600',
      info: 'bg-blue-500 border-blue-600',
      turn: 'bg-purple-500 border-purple-600'
    }
    
    return typeClasses[this.typeValue] || typeClasses.info
  }
}