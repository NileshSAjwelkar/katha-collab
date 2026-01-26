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
    
    // Add progress bar
    this.addProgressBar()
    
    // Animate in with a slight delay for smoother effect
    requestAnimationFrame(() => {
      this.element.classList.remove('translate-x-full', 'opacity-0')
      this.element.classList.add('translate-x-0', 'opacity-100')
      
      // Add a slight bounce effect
      setTimeout(() => {
        this.element.style.transform = 'translateX(-4px)'
        setTimeout(() => {
          this.element.style.transform = 'translateX(0px)'
        }, 100)
      }, 200)
    })
    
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
    
    // Animate out with scale down effect
    this.element.classList.remove('translate-x-0', 'opacity-100')
    this.element.classList.add('translate-x-full', 'opacity-0', 'scale-95')
    
    // Remove from DOM after animation
    setTimeout(() => {
      if (this.element && this.element.parentNode) {
        this.element.remove()
      }
    }, 500)
  }

  close() {
    this.hide()
  }

  addProgressBar() {
    if (this.durationValue > 0) {
      const progressBar = document.createElement('div')
      progressBar.className = 'absolute bottom-0 left-0 h-1 bg-current opacity-30 transition-all ease-linear rounded-b-lg'
      progressBar.style.width = '100%'
      progressBar.style.transitionDuration = `${this.durationValue}ms`
      
      this.element.style.position = 'relative'
      this.element.appendChild(progressBar)
      
      // Start progress animation
      requestAnimationFrame(() => {
        progressBar.style.width = '0%'
      })
    }
  }

  getTypeClasses() {
    const typeClasses = {
      success: 'border-green-500 text-green-800',
      error: 'border-red-500 text-red-800', 
      warning: 'border-yellow-500 text-yellow-800',
      info: 'border-blue-500 text-blue-800',
      turn: 'border-purple-500 text-purple-800'
    }
    
    return typeClasses[this.typeValue] || typeClasses.info
  }
}