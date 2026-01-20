import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="notifications"
export default class extends Controller {
  static targets = ["counter"]
  
  connect() {
    // Add a subtle animation when notifications update
    this.animateCounter()
  }

  counterTargetConnected() {
    // Animate when counter updates
    this.animateCounter()
  }

  animateCounter() {
    if (this.hasCounterTarget) {
      // Add a brief pulse animation to draw attention
      this.counterTarget.classList.add('animate-pulse')
      
      setTimeout(() => {
        if (this.hasCounterTarget) {
          this.counterTarget.classList.remove('animate-pulse')
        }
      }, 1000)
    }
  }
}