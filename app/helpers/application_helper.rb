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
    when "draft"
      "bg-gray-100 text-gray-800 dark:bg-gray-700 dark:text-gray-300"
    when "open_for_participants"
      "bg-green-100 text-green-800 dark:bg-green-800 dark:text-green-200"
    when "in_progress"
      "bg-blue-100 text-blue-800 dark:bg-blue-800 dark:text-blue-200"
    when "completed"
      "bg-purple-100 text-purple-800 dark:bg-purple-800 dark:text-purple-200"
    when "cancelled"
      "bg-red-100 text-red-800 dark:bg-red-800 dark:text-red-200"
    else
      "bg-gray-100 text-gray-800 dark:bg-gray-700 dark:text-gray-300"
    end
  end

  def toast_notification(message, type: "info", title: nil, duration: 5000)
    # Generate JavaScript to show toast using the Manual JS system
    javascript_tag do
      raw "if (window.showToast) { window.showToast('#{j(message)}', '#{j(title)}', '#{type}', #{duration}); }"
    end
  end

  # Toast notification helpers for views
  def toast_button(text, message, title = nil, type = "info", **options)
    css_classes = options[:class] || "px-4 py-2 rounded-lg font-medium transition-colors duration-200"
    onclick = "window.show#{type.capitalize}Toast('#{j(message)}'#{title ? ", '#{j(title)}'" : ''}); return false;"
    
    button_tag(text, onclick: onclick, class: css_classes, **options.except(:class))
  end
  
  def toast_link(text, message, title = nil, type = "info", **options)
    css_classes = options[:class] || "text-blue-600 hover:text-blue-800"
    onclick = "window.show#{type.capitalize}Toast('#{j(message)}'#{title ? ", '#{j(title)}'" : ''}); return false;"
    
    link_to(text, "#", onclick: onclick, class: css_classes, **options.except(:class))
  end
  
  # Generate a toast trigger element (useful in Turbo Stream responses)
  def toast_script(message, title = nil, type = "info", duration = nil)
    dur = duration || 5000
    content_tag(:div, nil,
      data: { toast_trigger: "", toast_message: message, toast_title: title || "", toast_type: type, toast_duration: dur },
      style: "display:none"
    )
  end

  # Helper to display story status message
  def story_status_message(story, user)
    if story.draft?
      "Story is in draft mode"
    elsif story.in_progress?
      "Story session in progress"
    elsif story.completed?
      "Story completed"
    elsif story.cancelled?
      "Story cancelled"
    elsif story.participants.include?(user)
      "You're participating in this story"
    else
      "Story is #{story.status.humanize.downcase}"
    end
  end
end
