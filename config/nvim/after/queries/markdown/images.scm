; extends

(fenced_code_block
  (info_string (language) @lang)
  (#eq? @lang "d2")
  (code_fence_content) @image.content
  (#set! injection.language "d2")
  (#set! image.ext "chart.d2")
) @image

(fenced_code_block
  (info_string (language) @lang)
  (#any-of? @lang "dot" "graphviz")
  (code_fence_content) @image.content
  (#set! injection.language "dot")
  (#set! image.ext "chart.dot")
) @image
