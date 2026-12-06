;; extends

; Match variable declarations (const/let/var x = ...)
; @symbol on value: matches the exact same node as aerial's built-in arrow_function rule
; and the hook rule below, so aerial's built-in dedup (symbol_node == parent_node) skips duplicates.
(lexical_declaration
  (variable_declarator
    name: (identifier) @name
    value: (_) @symbol)
  (#set! "kind" "Variable")) @start

(variable_declaration
  (variable_declarator
    name: (identifier) @name
    value: (_) @symbol)
  (#set! "kind" "Variable")) @start

; Match React useState destructuring (const [x, xSet] = useState(...)) as Variable x
(lexical_declaration
  (variable_declarator
    name: (array_pattern . (identifier) @name)
    value: (call_expression
      function: (identifier) @_hook
      (#eq? @_hook "useState")) @symbol)
  (#set! "kind" "Variable")) @start

; Match React hooks (e.g. useEffect, useState, useExtend)
(call_expression
  function: (identifier) @name
  (#match? @name "^use[A-Z]")
  (#set! "kind" "Function")) @symbol

; Match React hooks called as properties (e.g. React.useEffect)
(call_expression
  function: (member_expression
    property: (property_identifier) @name
    (#match? @name "^use[A-Z]"))
  (#set! "kind" "Function")) @symbol

; Match JSX self-closing elements
(jsx_self_closing_element
  name: (_) @name
  (#set! "kind" "Object")) @symbol

; Match JSX elements with open and close tags
(jsx_element
  open_tag: (jsx_opening_element
    name: (_) @name)
  (#set! "kind" "Object")) @symbol
