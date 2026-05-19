((comment) @injection.content
  (#set! injection.language "comment"))

(((comment) @_jsdoc_comment
  (#match? @_jsdoc_comment "(?s)^/[*][*][^*].*[*]/$")) @injection.content
  (#set! injection.language "jsdoc"))

(((comment) @_reference
  (#match? @_reference "^///\\s+<reference\\s+types=\"\\S+\"\\s*/>\\s*$")) @injection.content
  (#set! injection.language "html"))

((regex) @injection.content
  (#set! injection.language "regex"))

; --- styled-components (incl. typed props) ---------------------------------
; Inject CSS for any tagged template whose tag expression references
; styled / css / keyframes / createGlobalStyle. Matching the *source text* of
; the whole `function` node (instead of enumerating AST shapes) also covers the
; cases Zed's built-in query misses:
;   styled.div<{ $active: boolean }>`...`   -> instantiation_expression
;   styled(Base)<Props>`...`                -> generic on a wrapped component
;   styled.div.attrs(p => ({}))`...`        -> .attrs / .withConfig chains
;   styled.div.attrs<Props>(...)`...`       -> generic .attrs
;   keyframes`...`  /  createGlobalStyle`...`
((call_expression
   function: (_) @_styled
   arguments: (template_string
     (string_fragment) @injection.content))
 (#match? @_styled "^(styled|css|keyframes|createGlobalStyle)\\b")
 (#set! injection.language "css")
 ; Join every string_fragment of the template into ONE css parse so an
 ; interpolation splitting a declaration (e.g. `transition: ${fn};`) does not
 ; leave the next fragment starting with a dangling `;`, which tree-sitter-css
 ; turns into an ERROR that swallows highlighting for the rest of the block.
 (#set! injection.combined))

; A tag carrying a *bare type-reference* generic -- styled.div<Props>`...` --
; is NOT a call_expression. tree-sitter-typescript's tagged-template rule has
; no type_arguments slot and `styled.div<Props>` is ambiguous with a
; comparison, so the GLR parser resolves it as the chain
; `(styled.div < Props) > `...``: an outer binary_expression whose right
; operand is the template_string. Match that shape so typed props still get
; CSS. (The inline-object form styled.div<{ ... }>`...` keeps working through
; the call_expression rule above, via grammar error-recovery.)
((binary_expression
   right: (template_string
     (string_fragment) @injection.content)) @_styled
 (#match? @_styled "^(styled|css|keyframes|createGlobalStyle)\\b")
 (#set! injection.language "css")
 (#set! injection.combined))
; ---------------------------------------------------------------------------

(call_expression
  function: (identifier) @_name
  (#eq? @_name "html")
  arguments: (template_string) @injection.content
  (#set! injection.language "html"))

(call_expression
  function: (identifier) @_name
  (#eq? @_name "js")
  arguments: (template_string
    (string_fragment) @injection.content
    (#set! injection.language "javascript")))

(call_expression
  function: (identifier) @_name
  (#eq? @_name "json")
  arguments: (template_string
    (string_fragment) @injection.content
    (#set! injection.language "json")))

(call_expression
  function: (identifier) @_name
  (#eq? @_name "sql")
  arguments: (template_string
    (string_fragment) @injection.content
    (#set! injection.language "sql")))

(call_expression
  function: (identifier) @_name
  (#eq? @_name "ts")
  arguments: (template_string
    (string_fragment) @injection.content
    (#set! injection.language "typescript")))

(call_expression
  function: (identifier) @_name
  (#match? @_name "^ya?ml$")
  arguments: (template_string
    (string_fragment) @injection.content
    (#set! injection.language "yaml")))

(call_expression
  function: (identifier) @_name
  (#match? @_name "^g(raph)?ql$")
  arguments: (template_string
    (string_fragment) @injection.content
    (#set! injection.language "graphql")))

(call_expression
  function: (identifier) @_name
  (#match? @_name "^g(raph)?ql$")
  arguments: (arguments
    (template_string
      (string_fragment) @injection.content
      (#set! injection.language "graphql"))))

(call_expression
  function: (identifier) @_name
  (#match? @_name "^iso$")
  arguments: (arguments
    (template_string
      (string_fragment) @injection.content
      (#set! injection.language "isograph"))))

; Angular Component template injection
(call_expression
  function: [
    (identifier) @_decorator
    (#eq? @_decorator "Component")
    (member_expression
      property: (property_identifier) @_decorator
      (#eq? @_decorator "Component"))
  ]
  arguments: (arguments
    (object
      (pair
        key: (property_identifier) @_prop
        (#eq? @_prop "template")
        value: [
          (string) @injection.content
          (template_string) @injection.content
          (template_string
            (string_fragment) @injection.content)
        ])))
  (#set! injection.language "angular"))

; Angular Component styles injection
(call_expression
  function: [
    (identifier) @_decorator
    (#eq? @_decorator "Component")
    (member_expression
      property: (property_identifier) @_decorator
      (#eq? @_decorator "Component"))
  ]
  arguments: (arguments
    (object
      (pair
        key: (property_identifier) @_prop
        (#eq? @_prop "styles")
        value: [
          (string) @injection.content
          (template_string) @injection.content
          (template_string
            (string_fragment) @injection.content)
          (array
            (string) @injection.content)
          (array
            (template_string) @injection.content)
          (array
            (template_string
              (string_fragment)) @injection.content)
        ])))
  (#set! injection.language "css"))

; Parse the contents of strings and tagged template
; literals with leading ECMAScript comments:
; '/* html */' or '/*html*/'
(((comment) @_ecma_comment
  [
    (string
      (string_fragment) @injection.content)
    (template_string
      (string_fragment) @injection.content)
  ])
  (#match? @_ecma_comment "^\\/\\*\\s*html\\s*\\*\\/")
  (#set! injection.language "html"))

; '/* sql */' or '/*sql*/'
(((comment) @_ecma_comment
  [
    (string
      (string_fragment) @injection.content)
    (template_string
      (string_fragment) @injection.content)
  ])
  (#match? @_ecma_comment "^\\/\\*\\s*sql\\s*\\*\\/")
  (#set! injection.language "sql"))

; '/* gql */' or '/*gql*/'
; '/* graphql */' or '/*graphql*/'
(((comment) @_ecma_comment
  [
    (string
      (string_fragment) @injection.content)
    (template_string
      (string_fragment) @injection.content)
  ])
  (#match? @_ecma_comment "^\\/\\*\\s*(gql|graphql)\\s*\\*\\/")
  (#set! injection.language "graphql"))

; '/* css */' or '/*css*/'
(((comment) @_ecma_comment
  [
    (string
      (string_fragment) @injection.content)
    (template_string
      (string_fragment) @injection.content)
  ])
  (#match? @_ecma_comment "^\\/\\*\\s*(css)\\s*\\*\\/")
  (#set! injection.language "css"))
