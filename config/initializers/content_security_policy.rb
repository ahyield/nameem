# Be sure to restart your server when you modify this file.

# Limits what a page can embed and who can embed it. Scripts and styles aren't restricted yet: the pages still
# use inline handlers and load modules from two CDNs, which would have to move first.
Rails.application.configure do
  config.content_security_policy do |policy|
    policy.base_uri        :self
    policy.object_src      :none
    policy.frame_ancestors :self
    policy.frame_src       :self,
                           "https://www.youtube.com", "https://www.youtube-nocookie.com", "https://player.vimeo.com",
                           "https://platform.twitter.com", "https://platform.x.com", # embedded tweets
                           "https://challenges.cloudflare.com" # Turnstile
  end
end
