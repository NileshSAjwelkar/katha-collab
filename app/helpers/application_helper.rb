module ApplicationHelper
  def nav_link_classes(path)
    base_classes = "flex items-center px-4 py-2 rounded-lg transition-colors duration-200"
    active_classes = "bg-gray-800 text-white"
    inactive_classes = "text-gray-300 hover:bg-gray-800 hover:text-white"
    
    if current_page?(path)
      "#{base_classes} #{active_classes}"
    else
      "#{base_classes} #{inactive_classes}"
    end
  end

  def story_status_classes(status)
    case status.to_s
    when 'draft'
      'bg-gray-100 text-gray-800 dark:bg-gray-700 dark:text-gray-300'
    when 'open_for_participants'
      'bg-green-100 text-green-800 dark:bg-green-800 dark:text-green-200'
    when 'in_progress'
      'bg-blue-100 text-blue-800 dark:bg-blue-800 dark:text-blue-200'
    when 'completed'
      'bg-purple-100 text-purple-800 dark:bg-purple-800 dark:text-purple-200'
    when 'cancelled'
      'bg-red-100 text-red-800 dark:bg-red-800 dark:text-red-200'
    else
      'bg-gray-100 text-gray-800 dark:bg-gray-700 dark:text-gray-300'
    end
  end

  def toast_notification(message, type: 'info', title: nil, duration: 5000)
    toast_id = SecureRandom.hex(8)
    render partial: 'shared/toast', locals: {
      toast_id: toast_id,
      message: message,
      title: title,
      type: type,
      duration: duration
    }
  end
end
