class ExamplesController < ApplicationController
  # This controller demonstrates how to use the global toast system

  def index
    # Just show the examples page
  end

  # Example: Success action with redirect
  def create_success_example
    # Simulate some successful operation
    sleep(0.1) # Simulate work
    
    flash_success("Item created successfully!", "Great job!")
    redirect_to examples_path
  end

  # Example: Error action with redirect
  def create_error_example
    # Simulate some failed operation
    sleep(0.1) # Simulate work
    
    flash_error("Unable to create item. Please try again.", "Oops!")
    redirect_to examples_path
  end

  # Example: Warning action
  def warning_example
    flash_warning("This action cannot be undone.", "Are you sure?")
    redirect_to examples_path
  end

  # Example: Info action
  def info_example
    flash_info("Your profile has been updated successfully.", "Information")
    redirect_to examples_path
  end

  # Example: Custom toast with specific duration
  def custom_example
    flash_toast("This message will disappear in 2 seconds", "Custom Toast", "info", 2000)
    redirect_to examples_path
  end

  # Example: Real-time toast via Turbo Stream (AJAX)
  def realtime_example
    respond_to do |format|
      format.turbo_stream do
        # Broadcast directly to page without redirect
        render turbo_stream: turbo_stream.append("toast_container", "
          <script>
            window.showSuccessToast('Real-time notification sent!', 'Live Update');
          </script>
        ")
      end
      format.html { redirect_to examples_path }
    end
  end

  # Example: Multiple toasts at once
  def multiple_example
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: turbo_stream.append("toast_container", "
          <script>
            setTimeout(() => window.showInfoToast('First message', 'Step 1'), 100);
            setTimeout(() => window.showWarningToast('Second message', 'Step 2'), 800);
            setTimeout(() => window.showSuccessToast('All done!', 'Step 3'), 1500);
          </script>
        ")
      end
      format.html do
        flash_info("Multiple toasts demonstration completed!")
        redirect_to examples_path
      end
    end
  end

  # Example: Long-lived toast (no auto-hide)
  def persistent_example
    flash_toast("This message won't disappear automatically", "Persistent Toast", "warning", 0)
    redirect_to examples_path
  end
end