module Jekyll
  module HideCustomBibtex
    def hideCustomBibtex(input)
      keywords = @context.registers[:site].config['filtered_bibtex_keywords']

      keywords.each do |keyword|
        # Match field assignments only (e.g. "pdf = {...}"), not @type{key,} lines.
        input = input.gsub(/^\s*#{Regexp.escape(keyword)}\s*=.*$\n?/i, '')
      end

      input
    end
  end
end

Liquid::Template.register_filter(Jekyll::HideCustomBibtex)
