// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
import "@hotwired/turbo-rails"
import "controllers"
import "channels"

// Define helper functions first
function getTypeClasses(type) {
  const classes = {
    success: 'border-green-500 text-green-800',
    error: 'border-red-500 text-red-800', 
    warning: 'border-yellow-500 text-yellow-800',
    info: 'border-blue-500 text-blue-800',
    turn: 'border-purple-500 text-purple-800'
  }
  return classes[type] || classes.info;
}

function getIcon(type) {
  const icons = {
    success: '<svg class="w-5 h-5 text-green-600" fill="currentColor" viewBox="0 0 20 20"><path fill-rule="evenodd" d="M10 18a8 8 0 100-16 8 8 0 000 16zm3.707-9.293a1 1 0 00-1.414-1.414L9 10.586 7.707 9.293a1 1 0 00-1.414 1.414l2 2a1 1 0 001.414 0l4-4z" clip-rule="evenodd"/></svg>',
    error: '<svg class="w-5 h-5 text-red-600" fill="currentColor" viewBox="0 0 20 20"><path fill-rule="evenodd" d="M10 18a8 8 0 100-16 8 8 0 000 16zM8.707 7.293a1 1 0 00-1.414 1.414L8.586 10l-1.293 1.293a1 1 0 101.414 1.414L10 11.414l1.293 1.293a1 1 0 001.414-1.414L11.414 10l1.293-1.293a1 1 0 00-1.414-1.414L10 8.586 8.707 7.293z" clip-rule="evenodd"/></svg>',
    warning: '<svg class="w-5 h-5 text-yellow-600" fill="currentColor" viewBox="0 0 20 20"><path fill-rule="evenodd" d="M8.257 3.099c.765-1.36 2.722-1.36 3.486 0l5.58 9.92c.75 1.334-.213 2.98-1.742 2.98H4.42c-1.53 0-2.493-1.646-1.743-2.98l5.58-9.92zM11 13a1 1 0 11-2 0 1 1 0 012 0zm-1-8a1 1 0 00-1 1v3a1 1 0 002 0V6a1 1 0 00-1-1z" clip-rule="evenodd"/></svg>',
    info: '<svg class="w-5 h-5 text-blue-600" fill="currentColor" viewBox="0 0 20 20"><path fill-rule="evenodd" d="M18 10a8 8 0 11-16 0 8 8 0 0116 0zm-7-4a1 1 0 11-2 0 1 1 0 012 0zM9 9a1 1 0 000 2v3a1 1 0 001 1h1a1 1 0 100-2v-3a1 1 0 00-1-1H9z" clip-rule="evenodd"/></svg>',
    turn: '<svg class="w-5 h-5 text-purple-600" fill="currentColor" viewBox="0 0 20 20"><path fill-rule="evenodd" d="M10 2a1 1 0 011 1v1.323l3.954 1.582 1.599-.8a1 1 0 01.894 1.79l-1.233.616 1.738 5.42a1 1 0 01-.285 1.05A3.989 3.989 0 0115 14a3.989 3.989 0 01-2.667-1.019 1 1 0 01-.285-1.05l1.715-5.349L11 7.618V9a1 1 0 11-2 0V7.618L6.237 6.582l1.715 5.349a1 1 0 01-.285 1.05A3.989 3.989 0 015 14a3.989 3.989 0 01-2.667-1.019 1 1 0 01-.285-1.05l1.738-5.42-1.233-.617a1 1 0 01.894-1.788l1.599.799L9 4.323V3a1 1 0 011-1z" clip-rule="evenodd"/></svg>'
  }
  return icons[type] || icons.info;
}

// Global toast function accessible from anywhere - define IMMEDIATELY and multiple ways
const showToastFunction = function(message, title = "", type = "info", duration = 5000) {
  console.log('Global showToast called:', { message, title, type, duration });
  
  const toastContainer = document.getElementById('toast_container');
  if (!toastContainer) {
    console.error('Toast container not found');
    return;
  }
  
  const toastId = 'global_' + Math.random().toString(36).substring(2, 15);
  
  // Create the toast element
  const toast = document.createElement('div');
  toast.id = toastId;
  toast.className = 'max-w-sm w-full bg-white border-l-4 rounded-lg shadow-xl transform translate-x-full opacity-0 transition-all duration-500 ease-out hover:shadow-2xl relative';
  toast.classList.add(getTypeClasses(type));
  
  toast.innerHTML = `
    <div class="flex items-start p-4">
      <div class="flex-shrink-0 mr-3">
        ${getIcon(type)}
      </div>
      <div class="flex-1">
        ${title ? `<p class="text-sm font-semibold text-gray-900">${title}</p>` : ''}
        <p class="text-sm text-gray-600 ${title ? 'mt-1' : ''}">${message}</p>
      </div>
      <button onclick="this.parentNode.parentNode.remove()" class="ml-2 text-gray-400 hover:text-gray-600">
        <svg class="w-4 h-4" fill="currentColor" viewBox="0 0 20 20">
          <path fill-rule="evenodd" d="M4.293 4.293a1 1 0 011.414 0L10 8.586l4.293-4.293a1 1 0 111.414 1.414L11.414 10l4.293 4.293a1 1 0 01-1.414 1.414L10 11.414l-4.293 4.293a1 1 0 01-1.414-1.414L8.586 10 4.293 5.707a1 1 0 010-1.414z" clip-rule="evenodd"/>
        </svg>
      </button>
    </div>
  `;
  
  // Add progress bar
  if (duration > 0) {
    const progressBar = document.createElement('div');
    progressBar.className = 'absolute bottom-0 left-0 h-1 bg-current opacity-30 transition-all ease-linear rounded-b-lg';
    progressBar.style.width = '100%';
    progressBar.style.transitionDuration = `${duration}ms`;
    toast.appendChild(progressBar);
    
    // Start progress animation after a brief delay
    setTimeout(() => {
      progressBar.style.width = '0%';
    }, 50);
  }
  
  // Add to container
  toastContainer.appendChild(toast);
  
  // Trigger slide-in animation
  requestAnimationFrame(() => {
    toast.classList.remove('translate-x-full', 'opacity-0');
    toast.classList.add('translate-x-0', 'opacity-100');
    
    // Add bounce effect
    setTimeout(() => {
      toast.style.transform = 'translateX(-4px)';
      setTimeout(() => {
        toast.style.transform = 'translateX(0px)';
      }, 100);
    }, 200);
  });
  
  // Auto-hide after duration
  if (duration > 0) {
    setTimeout(() => {
      toast.classList.remove('translate-x-0', 'opacity-100');
      toast.classList.add('translate-x-full', 'opacity-0', 'scale-95');
      
      setTimeout(() => {
        if (toast && toast.parentNode) {
          toast.remove();
        }
      }, 500);
    }, duration);
  }
  
  console.log('Global toast created:', toastId);
};

// Define the function in multiple ways to ensure availability
window.showToast = showToastFunction;
window.globalShowToast = showToastFunction;
if (!window.KathaCollab) window.KathaCollab = {};
window.KathaCollab.showToast = showToastFunction;

console.log('Application.js loaded - showToast defined:', typeof window.showToast);

// Also set up the function when DOM is ready
document.addEventListener('DOMContentLoaded', function() {
  console.log('DOM loaded from application.js, showToast available:', typeof window.showToast);
  // Ensure function is still available
  if (!window.showToast) {
    window.showToast = showToastFunction;
    console.log('Re-defined showToast on DOM ready');
  }
});

// And when Turbo loads
document.addEventListener('turbo:load', function() {
  console.log('Turbo loaded from application.js, showToast available:', typeof window.showToast);
  // Ensure function is still available  
  if (!window.showToast) {
    window.showToast = showToastFunction;
    console.log('Re-defined showToast on Turbo load');
  }
});

function getIcon(type) {
  const icons = {
    success: '<svg class="w-5 h-5 text-green-600" fill="currentColor" viewBox="0 0 20 20"><path fill-rule="evenodd" d="M10 18a8 8 0 100-16 8 8 0 000 16zm3.707-9.293a1 1 0 00-1.414-1.414L9 10.586 7.707 9.293a1 1 0 00-1.414 1.414l2 2a1 1 0 001.414 0l4-4z" clip-rule="evenodd"/></svg>',
    error: '<svg class="w-5 h-5 text-red-600" fill="currentColor" viewBox="0 0 20 20"><path fill-rule="evenodd" d="M10 18a8 8 0 100-16 8 8 0 000 16zM8.707 7.293a1 1 0 00-1.414 1.414L8.586 10l-1.293 1.293a1 1 0 101.414 1.414L10 11.414l1.293 1.293a1 1 0 001.414-1.414L11.414 10l1.293-1.293a1 1 0 00-1.414-1.414L10 8.586 8.707 7.293z" clip-rule="evenodd"/></svg>',
    warning: '<svg class="w-5 h-5 text-yellow-600" fill="currentColor" viewBox="0 0 20 20"><path fill-rule="evenodd" d="M8.257 3.099c.765-1.36 2.722-1.36 3.486 0l5.58 9.92c.75 1.334-.213 2.98-1.742 2.98H4.42c-1.53 0-2.493-1.646-1.743-2.98l5.58-9.92zM11 13a1 1 0 11-2 0 1 1 0 012 0zm-1-8a1 1 0 00-1 1v3a1 1 0 002 0V6a1 1 0 00-1-1z" clip-rule="evenodd"/></svg>',
    info: '<svg class="w-5 h-5 text-blue-600" fill="currentColor" viewBox="0 0 20 20"><path fill-rule="evenodd" d="M18 10a8 8 0 11-16 0 8 8 0 0116 0zm-7-4a1 1 0 11-2 0 1 1 0 012 0zM9 9a1 1 0 000 2v3a1 1 0 001 1h1a1 1 0 100-2v-3a1 1 0 00-1-1H9z" clip-rule="evenodd"/></svg>',
    turn: '<svg class="w-5 h-5 text-purple-600" fill="currentColor" viewBox="0 0 20 20"><path fill-rule="evenodd" d="M10 2a1 1 0 011 1v1.323l3.954 1.582 1.599-.8a1 1 0 01.894 1.79l-1.233.616 1.738 5.42a1 1 0 01-.285 1.05A3.989 3.989 0 0115 14a3.989 3.989 0 01-2.667-1.019 1 1 0 01-.285-1.05l1.715-5.349L11 7.618V9a1 1 0 11-2 0V7.618L6.237 6.582l1.715 5.349a1 1 0 01-.285 1.05A3.989 3.989 0 015 14a3.989 3.989 0 01-2.667-1.019 1 1 0 01-.285-1.05l1.738-5.42-1.233-.617a1 1 0 01.894-1.788l1.599.799L9 4.323V3a1 1 0 011-1z" clip-rule="evenodd"/></svg>'
  }
  return icons[type] || icons.info;
}

// Specific toast type functions that the controller expects
window.showSuccessToast = function(message, title = 'Success', duration = 5000) {
  return showToastFunction(message, title, 'success', duration);
};

window.showErrorToast = function(message, title = 'Error', duration = 5000) {
  return showToastFunction(message, title, 'error', duration);
};

window.showWarningToast = function(message, title = 'Warning', duration = 5000) {
  return showToastFunction(message, title, 'warning', duration);
};

window.showInfoToast = function(message, title = 'Info', duration = 5000) {
  return showToastFunction(message, title, 'info', duration);
};

window.showTurnToast = function(message, title = 'Your Turn', duration = 10000) {
  return showToastFunction(message, title, 'turn', duration);
};

// Ensure these functions are available on DOM ready and Turbo load
function ensureSpecificToastFunctions() {
  if (!window.showSuccessToast) {
    window.showSuccessToast = function(message, title = 'Success', duration = 5000) {
      return showToastFunction(message, title, 'success', duration);
    };
  }
  
  if (!window.showErrorToast) {
    window.showErrorToast = function(message, title = 'Error', duration = 5000) {
      return showToastFunction(message, title, 'error', duration);
    };
  }
  
  if (!window.showWarningToast) {
    window.showWarningToast = function(message, title = 'Warning', duration = 5000) {
      return showToastFunction(message, title, 'warning', duration);
    };
  }
  
  if (!window.showInfoToast) {
    window.showInfoToast = function(message, title = 'Info', duration = 5000) {
      return showToastFunction(message, title, 'info', duration);
    };
  }
  
  if (!window.showTurnToast) {
    window.showTurnToast = function(message, title = 'Your Turn', duration = 10000) {
      return showToastFunction(message, title, 'turn', duration);
    };
  }
}

// Update existing DOM ready listener to include specific functions
document.addEventListener('DOMContentLoaded', function() {
  console.log('DOM loaded from application.js, showToast available:', typeof window.showToast);
  // Ensure function is still available
  if (!window.showToast) {
    window.showToast = showToastFunction;
    console.log('Re-defined showToast on DOM ready');
  }
  
  // Ensure specific toast functions are available
  ensureSpecificToastFunctions();
  console.log('Specific toast functions defined:', {
    showSuccessToast: typeof window.showSuccessToast,
    showErrorToast: typeof window.showErrorToast,
    showWarningToast: typeof window.showWarningToast,
    showInfoToast: typeof window.showInfoToast,
    showTurnToast: typeof window.showTurnToast
  });
});

// Update existing Turbo load listener to include specific functions
document.addEventListener('turbo:load', function() {
  console.log('Turbo loaded from application.js, showToast available:', typeof window.showToast);
  // Ensure function is still available  
  if (!window.showToast) {
    window.showToast = showToastFunction;
    console.log('Re-defined showToast on Turbo load');
  }
  
  // Ensure specific toast functions are available
  ensureSpecificToastFunctions();
  console.log('Specific toast functions ensured on Turbo load');
});
