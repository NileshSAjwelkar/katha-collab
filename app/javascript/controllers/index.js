// Import and register all your controllers from the importmap via controllers/**/*_controller
import { application } from "controllers/application"
import { eagerLoadControllersFrom } from "@hotwired/stimulus-loading"

// Debug logging
console.log("🎮 Stimulus application starting:", application)

// Load all controllers automatically
eagerLoadControllersFrom("controllers", application)

// Add debug logging after loading
setTimeout(() => {
  console.log("📋 Registered controllers:", application.controllers.map(c => c.identifier))
}, 1000)
