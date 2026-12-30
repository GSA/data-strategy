# frozen_string_literal: true

require "minitest/autorun"
require "nokogiri"
require "pathname"

class FooterTest < Minitest::Test
  SITE = Pathname.new(File.expand_path("../_site", __dir__))
  REQUIRED_LINKS = [
    ["About GSA", "https://www.gsa.gov/about-gsa"],
    ["Accessibility statement", "https://www.gsa.gov/website-information/accessibility-statement"],
    ["FOIA requests", "https://www.gsa.gov/reference/freedom-of-information-act-foia"],
    ["No FEAR Act data", "https://www.gsa.gov/reference/civil-rights-programs/the-no-fear-act"],
    ["Office of the Inspector General", "https://www.gsaig.gov"],
    ["Performance reports", "https://www.gsa.gov/about-gsa/newsroom/budget-and-performance"],
    ["Privacy policy", "https://www.gsa.gov/website-information/website-policies#privacy"]
  ].freeze

  def self.pages
    SITE.glob("**/*.html").select do |path|
      html = path.read
      html.include?("<body") && !html.include?("http-equiv=\"refresh\"")
    end
  end

  def footer_of(path)
    footers = Nokogiri::HTML(path.read).css("footer")
    assert_equal 1, footers.size, "#{path} should have exactly one footer"
    footers.first
  end

  def home_footer
    footer_of(SITE.join("index.html"))
  end

  def text_of(node)
    node.text.gsub(/\s+/, " ").strip
  end

  def test_site_has_pages_to_check
    refute_empty self.class.pages
  end

  def test_every_page_has_one_footer_with_the_identifier
    self.class.pages.each do |path|
      assert footer_of(path).at_css(".usa-identifier"), "#{path} footer has no identifier"
    end
  end

  def test_masthead_shows_seal_domain_and_powered_by_wording
    footer = home_footer
    seal = footer.at_css(".usa-identifier__logo-img")
    assert_equal "GSA seal", seal["alt"]
    assert seal["src"].end_with?("/assets/img/gsa-seal-white.svg")
    assert_equal "strategy.data.gov", text_of(footer.at_css(".usa-identifier__identity-domain"))
    assert_equal "Powered by the U.S. General Services Administration",
                 text_of(footer.at_css(".usa-identifier__identity-disclaimer"))
  end

  def test_footer_omits_old_gsa_wording_and_tts
    self.class.pages.each do |path|
      text = text_of(footer_of(path))
      refute_match(/An official website of/i, text, path.to_s)
      refute_match(/Technology Transformation Services|\bTTS\b/, text, path.to_s)
    end
  end

  def test_required_links_are_listed_in_order
    links = home_footer.css("nav[aria-label='Important links'] a")
    assert_equal REQUIRED_LINKS, links.map { |a| [text_of(a), a["href"]] }
  end

  def test_usa_gov_section
    section = home_footer.at_css(".usa-identifier__section--usagov")
    assert_includes text_of(section), "Looking for U.S. government information and services?"
    assert_equal "https://www.usa.gov/", section.at_css("a")["href"]
  end

  def test_seal_is_served_from_the_site
    seal = SITE.join("assets/img/gsa-seal-white.svg")
    assert seal.file?
    assert_includes seal.read, "<svg"
  end

  def test_footer_stays_at_the_bottom_of_short_pages
    css = Pathname.new(File.expand_path("../assets/css/custom.css", __dir__)).read
    sticky_body = /body\s*\{[^}]*display:\s*flex[^}]*flex-direction:\s*column[^}]*min-height:\s*100vh/m
    assert css.match?(sticky_body), "custom.css should make body a full-height column"
  end
end
