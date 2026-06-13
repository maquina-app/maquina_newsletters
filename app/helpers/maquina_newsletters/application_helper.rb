module MaquinaNewsletters
  module ApplicationHelper
    # Maps a newsletter's status to a maquina_components badge variant.
    # Per spec §4 / theming knowledge:
    #   draft               -> :secondary
    #   approved/scheduled  -> :default
    #   sending             -> :warning
    #   sent                -> :success
    #   failed              -> :destructive
    def status_badge_variant(newsletter)
      case newsletter.status
      when "sent" then :success
      when "sending" then :warning
      when "failed" then :destructive
      when "approved", "scheduled" then :default
      else :secondary
      end
    end

    # Localized display label for a newsletter status (Newsletter::STATUSES).
    def newsletter_status_label(status)
      t("maquina_newsletters.statuses.#{status}")
    end

    # Renders a newsletter's rich-text body for display.
    #
    # Action Text attachments backed by Active Storage render through the host's
    # active_storage/blobs/_blob partial, which calls
    # `image_tag blob.representation(...)`. That resolves the variant into a URL
    # via `polymorphic_url`, which only works against a route set that defines
    # the rails_blob/representation routes — the HOST application's. During a
    # request Action Text renders content with the *current* controller's view
    # context as its renderer; because this engine is `isolate_namespace`d that
    # context uses the ENGINE's route set, where those routes don't exist, so
    # the render raises "Can't resolve image into URL: undefined method
    # 'to_model'".
    #
    # Action Text's own `action_controller_renderer` is built on a bare
    # ActionController::Base, whose routes are the application's. Rendering the
    # body through it makes attachment URLs resolve correctly.
    #
    # That renderer has no incoming request, so without an explicit host it
    # builds URLs against ActionDispatch's placeholder host ("example.org"),
    # which breaks the images. We give it the right host per context: the live
    # request's host on the web, and the mailer's configured host
    # (default_url_options) in emails — so the show page uses the real host and
    # delivered emails get absolute URLs.
    def newsletter_body(newsletter)
      renderer = ActionText::Content.action_controller_renderer
      env = newsletter_attachment_url_env
      renderer = renderer.new(env) if env.present?

      ActionText::Content.with_renderer(renderer) do
        newsletter.body.to_s.html_safe
      end
    end

    # Rack env (http_host/https) used to resolve Active Storage attachment URLs
    # when rendering a body. Prefers the live request; falls back to the mailer's
    # default_url_options when rendering an email (no request). Returns {} when
    # neither is available — the host must set default_url_options for emails.
    def newsletter_attachment_url_env
      req = request if respond_to?(:request)
      if req.try(:host).present?
        {http_host: req.host_with_port, https: req.ssl?}
      else
        opts = ::ActionMailer::Base.default_url_options || {}
        return {} if opts[:host].blank?

        host = opts[:port] ? "#{opts[:host]}:#{opts[:port]}" : opts[:host]
        {http_host: host, https: opts[:protocol].to_s == "https"}
      end
    end

    # Time-of-day options for the schedule dropdown: 8:00 AM to 8:00 PM in
    # 30-minute steps. Returns [label, value] pairs ("8:00 AM" => "08:00") for
    # options_for_select / f.select; the value is the HH:MM stored as
    # scheduled_time and composed into scheduled_at.
    def newsletter_time_options
      (480..1200).step(30).map do |minutes|
        hour, minute = minutes.divmod(60)
        value = format("%02d:%02d", hour, minute)
        period = (hour < 12) ? "AM" : "PM"
        hour12 = hour % 12
        hour12 = 12 if hour12.zero?
        ["#{hour12}:#{format("%02d", minute)} #{period}", value]
      end
    end

    # Fallback icon renderer for the engine's own views. The host app
    # (recuerd0 + maquina_components) normally provides a richer `icon_for`
    # via MaquinaComponents::IconsHelper; this placeholder is only used when
    # the engine renders standalone WITHOUT that gem, so views never crash on
    # a missing icon helper.
    #
    # The guard checks for the real gem helper rather than `method_defined?`:
    # at the point this module is defined, `icon_for` is never yet defined on
    # *this* module, so a `method_defined?` guard would always install the
    # placeholder — and then, when both helpers are mixed into a view (host
    # apps set `include_all_helpers = true`), this placeholder could shadow the
    # gem's real SVG `icon_for`. Skipping the definition entirely when the gem
    # is present guarantees the real icons win.
    gem_icons_helper = defined?(MaquinaComponents) &&
      MaquinaComponents.const_defined?(:IconsHelper)

    unless gem_icons_helper
      def icon_for(name, **options)
        css = options[:class]
        content_tag(:span, name.to_s, class: ["icon", css].compact.join(" "), data: {icon: name})
      end
    end
  end
end
