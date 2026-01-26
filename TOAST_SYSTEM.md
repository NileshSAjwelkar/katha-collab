# 🍞 Global Toast Notification System Documentation

## Overview

The Katha Collab application now has a comprehensive toast notification system that can be used throughout the application. The system supports:

- ✅ Real-time notifications via Action Cable
- ✅ Flash-based notifications (with page redirects) 
- ✅ Direct JavaScript calls
- ✅ Multiple toast types with beautiful animations
- ✅ Auto-dismiss with visual progress bars
- ✅ Manual dismissal
- ✅ Persistent toasts (no auto-hide)
- ✅ Turbo Stream integration

## Available Toast Types

- **success** - Green border, checkmark icon
- **error** - Red border, X icon  
- **warning** - Yellow border, warning icon
- **info** - Blue border, info icon
- **turn** - Purple border, special game turn icon

## Usage Methods

### 1. Controller Flash Messages (with redirect)

Include the `Toastable` concern in your controller (already included in `ApplicationController`):

```ruby
class YourController < ApplicationController
  # Toastable is already included in ApplicationController
  
  def your_action
    # Convenience methods (recommended)
    flash_success("Operation completed successfully!")
    flash_error("Something went wrong!")
    flash_warning("Please be careful!")
    flash_info("Just so you know...")
    
    # Custom flash toast with all options
    flash_toast("Custom message", "Title", "success", 3000)
    
    redirect_to some_path
  end
end
```

### 2. Real-time Toasts via Turbo Stream (AJAX)

For immediate feedback without page reload:

```ruby
class YourController < ApplicationController
  def ajax_action
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: turbo_stream.append("toast_container", "
          <script>
            window.showSuccessToast('Real-time notification!', 'Live Update');
          </script>
        ")
      end
      format.html { redirect_to fallback_path }
    end
  end
end
```

### 3. Direct JavaScript Usage

Use the global functions anywhere in your JavaScript:

```javascript
// Basic usage
window.showToast(message, title, type, duration);

// Convenience methods (recommended)
window.showSuccessToast(message, title);
window.showErrorToast(message, title);
window.showWarningToast(message, title);
window.showInfoToast(message, title);

// Examples
window.showSuccessToast("File uploaded successfully!", "Success!");
window.showErrorToast("Upload failed", "Error!");
window.showWarningToast("File size is large", "Warning!");
window.showInfoToast("Processing...", "Please wait");

// Custom options
window.showToast("Custom message", "Title", "info", 2000); // 2 second duration
window.showToast("Permanent message", "Alert", "warning", 0); // No auto-hide

// Manually remove a toast
const toastId = window.showToast("Message", "Title", "info");
window.removeToast(toastId);
```

### 4. In HTML/ERB Templates

```html
<!-- Direct JavaScript calls -->
<button onclick="window.showSuccessToast('Button clicked!', 'Success')">
  Click me!
</button>

<!-- With Rails helpers -->
<%= button_to "Test Toast", 
    your_path, 
    method: :post,
    onclick: "window.showInfoToast('Processing...', 'Please wait'); return true;" %>
```

## Flash Toast Data Structure

Flash toasts use this structure:

```ruby
flash[:toast] = {
  message: "Your message here",
  title: "Optional title", 
  type: "success", # success, error, warning, info, turn
  duration: 5000   # milliseconds, 0 = no auto-hide
}
```

## API Reference

### Global JavaScript Functions

- `window.showToast(message, title, type, duration)` - Main function
- `window.showSuccessToast(message, title)` - Green success toast (4s)
- `window.showErrorToast(message, title)` - Red error toast (6s)  
- `window.showWarningToast(message, title)` - Yellow warning toast (5s)
- `window.showInfoToast(message, title)` - Blue info toast (4s)
- `window.removeToast(toastId)` - Manually remove specific toast

### Ruby Controller Methods (via Toastable)

- `flash_toast(message, title, type, duration)` - Main method
- `flash_success(message, title)` - Success flash toast
- `flash_error(message, title)` - Error flash toast
- `flash_warning(message, title)` - Warning flash toast  
- `flash_info(message, title)` - Info flash toast

## Animation Features

- **Slide-in from right** with bounce effect
- **Smooth slide-out** on dismissal
- **Progress bar animation** showing remaining time
- **Hover effects** for enhanced interaction
- **Scale animation** on removal
- **Opacity transitions** for smooth appearance

## Configuration

### Default Durations

- Success: 4000ms (4 seconds)
- Error: 6000ms (6 seconds)
- Warning: 5000ms (5 seconds)
- Info: 4000ms (4 seconds)
- Custom: configurable

### Persistent Toasts

Set duration to `0` to prevent auto-hide:

```ruby
flash_toast("Important message", "Alert", "warning", 0)
```

```javascript
window.showToast("Important message", "Alert", "warning", 0);
```

## CSS Classes Used

The toast system uses Tailwind CSS classes:

- Container positioning and animations
- Type-specific border colors
- Progress bar styling
- Hover effects
- Responsive design

## Browser Compatibility

- ✅ Modern browsers (Chrome, Firefox, Safari, Edge)
- ✅ Mobile responsive
- ✅ Supports Turbo Drive navigation
- ✅ Works with importmap-rails

## Examples Page

Visit `/examples` to see all toast types and usage examples in action.

## Debugging

The system includes console logging for debugging:

```javascript
// Check if toast system is loaded
console.log('Toast system:', typeof window.showToast);

// Enable debug logging
window.toastDebug = true; // Add this to see detailed logs
```

## Integration with Existing Code

### Action Cable Notifications

The existing Action Cable system can trigger toasts:

```ruby
# In your broadcast method
def broadcast_notification
  ActionCable.server.broadcast("user_#{user.id}_notifications", {
    type: "toast",
    message: "New notification!",
    title: "Alert",
    toast_type: "info"
  })
end
```

### Model Callbacks

```ruby
class YourModel < ApplicationRecord
  after_create :notify_success
  after_destroy :notify_deletion
  
  private
  
  def notify_success
    # This would need to be called from controller context
    # Models should trigger, controllers should show toasts
  end
end
```

## Best Practices

1. **Use appropriate types** - success for confirmations, error for failures
2. **Keep messages concise** - Users scan quickly  
3. **Use titles sparingly** - Only when they add value
4. **Don't overuse** - Too many toasts become noise
5. **Test on mobile** - Ensure readability on small screens
6. **Use real-time for immediate feedback** - AJAX actions
7. **Use flash for post-redirect** - Form submissions

## Troubleshooting

### Toast Not Showing

1. Check browser console for JavaScript errors
2. Verify `#toast_container` exists in DOM
3. Confirm `window.showToast` is defined
4. Check for conflicting CSS

### Layout Issues

1. Verify Tailwind CSS is loaded
2. Check container positioning
3. Test on different screen sizes

### Flash Toasts Not Working

1. Confirm `Toastable` is included in controller
2. Check flash data structure
3. Verify redirect is happening after flash set

---

*This toast system provides a consistent, beautiful, and flexible notification system for the entire application. Happy toasting! 🍞*