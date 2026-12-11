# Forms and UI

Forms with schema validation, form and page standards, and design-system choices for a Next.js web client.

Updated: 2026-12-10

## Rules

- Build a short single-section form with react-hook-form, a zod schema and zodResolver, validating on blur. Why: One schema gives both the checks and the TypeScript type.
- Build a long or multi-step form as a page that owns its state, with step components that only render fields and a plain validate function per step. Why: Each step validates and saves on its own without a form library fighting the wizard.
- Give both form styles the same errors shape: a map of field name to message. Why: Every field primitive shows errors the same way.
- Clear a field's error as soon as the person edits that field. Why: Stale errors make a fixed field look broken.
- Map a server validation error onto the field it names, and show every other failed submit in one banner above the form. Why: The person sees the fix next to the field, and no error is only logged.
- Disable every field and the submit button while saving, and show a spinner in the button. Why: No double submit, and the wait is visible.
- Pass each field's own autocomplete token, such as email, current-password, new-password (on both new and confirm fields) or one-time-code. Why: Password managers and autofill work on every form, and the input's purpose is machine-readable.
- Tie each label to its input, set aria-invalid on a field in error, link its error text with aria-describedby, and announce a failed submit with role="alert". Why: Screen readers read the field and its problem together, and every error is described in text.
- Use one shared date input for every typed date, and ban raw type="date" with a lint rule. Why: Masking, parsing and calendar checks live in one module.
- Emit dates from the date input as ISO YYYY-MM-DD or an empty string, and report a parse error through a separate callback. Why: A bad date says what is wrong instead of "is required".
- Store a choice field's value as the stable id or code, and show the display name as its label. Why: Renaming a label never breaks form or API logic.
- Use a plain select for a small static list, and a debounced search-select for about ten or more options, server-backed or growing lists. Why: Long lists stay fast to search and cheap to load.
- Build every search-select on one shared core with a 300 ms debounce, a loading spinner, an empty message, keyboard navigation and click-outside to close. Why: Every picker behaves the same and is fixed in one place.
- Place a form page as breadcrumbs, a header, the form in one card, and Cancel beside submit at the foot of the card. Why: Every form reads the same.
- Leave a form on Cancel or success for a same-origin returnUrl, else the record's page, else the app home. Why: The person returns to where they started.
- Use a link styled as a button for an action that opens a page, and a button only for an action that runs in place. Why: Navigation works with middle-click, new tab and Back.
- Wrap each page in one container with a max width and a single flex gap between sections, with no margins on the sections. Why: Spacing stays even and is set in one place.
- Lay out a dashboard page in one order: breadcrumbs (below the top level), header with actions, optional stat cards, optional filters, content or empty state, then pagination. Why: The person finds the same thing in the same place on every page.
- Use a spacing scale of multiples of 4 px and nothing off the scale. Why: Off-scale values creep in and the layout drifts.
- Show a dense list as a table from 640 px and as a card list below it, rendering both and switching by breakpoint. Why: A table never has to survive a 375 px screen.
- Say why a filterable list is empty: "No items yet." with no rows, "No items match." when a filter hides them all. Why: The person knows whether to add a record or clear the filter.
- Make every pointer target at least 24 by 24 CSS px, and 44 by 44 CSS px for primary controls on touch screens. Why: 24 px is the WCAG 2.2 AA floor, and 44 px (the AAA level) is what fingers hit reliably.
- Show a visible focus ring on every interactive element with :focus-visible, at 3:1 contrast, never hidden under a sticky header or footer. Why: Keyboard users always see where they are.
- Hold text to 4.5:1 contrast (3:1 for large text) and control borders, icons and focus rings to 3:1, and give a light-surface variant to any accent color that fails. Why: Those are the WCAG AA minimums, and brand colors often fail on white.
- Show a success message after navigation through a flash stored in sessionStorage, drained on the next route and announced with role="status". Why: The message survives the route change, shows once, and reaches screen readers without moving focus.

## Sources

- https://www.w3.org/WAI/WCAG22/quickref/ — checked 2026-12-10
- https://www.w3.org/WAI/WCAG22/Understanding/target-size-minimum.html — checked 2026-12-10
- https://www.w3.org/WAI/WCAG22/Understanding/status-messages.html — checked 2026-12-10
- https://www.w3.org/WAI/WCAG22/Techniques/aria/ARIA21 — checked 2026-12-10
- https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Attributes/autocomplete — checked 2026-12-10
- https://react-hook-form.com/docs/useform — checked 2026-12-10
- https://zod.dev/ — checked 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10
