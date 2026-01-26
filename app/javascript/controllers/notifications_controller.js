import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="notifications"
export default class extends Controller {
  static targets = ["counter"]
  static values = { userId: Number }
  
  connect() {
    console.log("Notifications controller connected for user:", this.userIdValue)
    // Add a subtle animation when notifications update
    this.animateCounter()
    
    // Set up polling for notifications as fallback if Action Cable fails
    this.setupPolling()
  }

  disconnect() {
    if (this.pollingInterval) {
      clearInterval(this.pollingInterval)
    }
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

  setupPolling() {
    // Poll every 30 seconds for notification updates as fallback
    this.pollingInterval = setInterval(() => {
      this.fetchNotificationCount()
    }, 30000)
  }

  async fetchNotificationCount() {
    try {
      const response = await fetch(`/notifications/count.json`)
      if (response.ok) {
        const data = await response.json()
        this.updateCounter(data.count)
      }
    } catch (error) {
      console.log("Error fetching notification count:", error)
    }
  }

  updateCounter(count) {
    this.counterTargets.forEach(counter => {
      if (count > 0) {
        counter.textContent = count
        counter.style.display = 'flex'
        this.animateCounter()
      } else {
        counter.style.display = 'none'
      }
    })
  }
}