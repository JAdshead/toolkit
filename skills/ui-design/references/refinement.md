# Refinement rules

Rules for making a screen read clearly, distilled from *Refactoring UI* (Adam
Wathan and Steve Schoger). Use them when you build a screen, and to polish one
that already exists.

The project's `DESIGN.md` wins. It says **what** the palette, type scale,
spacing, radii and shadows are, and these rules say **how to use them**. A rule
here is never a reason to add a colour, font, size or shadow. If a fix needs a
value `DESIGN.md` doesn't have, propose adding it there first, and then use it.

Tailwind classes appear as examples. In other stacks, read them as the
equivalent token.

## How to run a pass

1. **Check the system first.** Run the [checks](#checks) across the whole app
   and count the hits. A few scattered ones are screen fixes, so carry on. Many,
   or the same one-off value repeated across screens, mean the system needs
   work before any screen does (S4).
2. **One screen, every state.** Empty, loading, one item, many items, long
   text, error.
3. **Squint test.** Blur your eyes or view the screen in greyscale. The one
   thing the screen is for should still be the first thing you see. If it
   isn't, start with Hierarchy: it fixes more than everything else combined.
4. **Walk the sections in order.** Later sections polish, but they can't rescue
   a screen whose hierarchy is wrong.
5. **Fix with existing tokens only**, then run the [checks](#checks) on the
   files you touched.

## 1. Systems

A design system is a short list of choices made once: the type scale, weights,
line heights, colours, spacing, sizes, shadows, radii, border widths and
opacities. Every screen picks from those lists. Without them, each screen
picks a slightly different value, and the app drifts.

**S1. Every value comes from a scale.** Font size, weight, line height, colour,
spacing, width, height, shadow, radius, border width, opacity, z-index and icon
size each have a short, predefined set in `DESIGN.md` and its tokens. Never
tune a value a pixel at a time.

**S2. Inline styles and one-off values are a smell.** A `style` attribute, an
arbitrary utility value (`p-[13px]`, `text-[10px]`, `bg-[#f5f5f5]`), or a class
used once to restyle a shared component is a decision made outside the system.
Each one needs a reason the system can't cover: a value computed at run time (a
progress bar's width, a colour the user picked), an email client, or a
third-party widget. Without a reason, move it to the nearest step.

**S3. Choose by elimination.** Guess a step, then try the steps on either side.
Usually two of the three look plainly wrong, and you're done. If neighbouring
steps look the same, the scale is too fine there. If none fits, the scale may
have a gap (S4).

**S4. Many breaches mean the system needs work.** Count the one-offs (see
[Checks](#checks)). A few scattered ones are screen fixes. Many, or the same
off-scale value repeated across screens (10px text in thirty places), mean the
system lacks a step people keep needing, or there is no system at all. Fix
`DESIGN.md` first, with the user: add the missing step, or define the scale.
Then move the screens onto it. Polishing screens on top of a missing system
only adds more one-offs.

**S5. Repeated patterns are components.** A button, card, badge or empty state
lives in one component or partial with named variants. It is never a class
string copied between screens, because the copies drift. A one-off variant is
either a variant to add to the component or a difference to remove.

## 2. Hierarchy

**H1. Decide what matters most, then make everything else step back.** A screen
has one primary thing, a few secondary things and some tertiary ones. Equal
weight everywhere reads as a wall.

**H2. Emphasise with weight and colour before size.** Size alone makes primary
text too big and supporting text too small to read. Use three text colours:
primary, secondary and muted. Use two or three weights: regular for body, and a
heavier one for emphasis. Never go below regular (400) for UI text. To quieten
text, lower its colour, not its weight.

**H3. Emphasise by de-emphasising.** If the important element won't stand out,
quieten what competes with it instead of making it louder. Inactive nav items
get a softer colour. A sidebar that competes with the content loses its
background.

**H4. Labels are a last resort.** `Label: value` gives every field equal weight.
Prefer data that explains itself by format or context (`$245 a night`,
`3 bedrooms`, `12 left in stock`). Where a label is needed, as in a row of
stats, make it the quiet part: small and muted, with a strong value. The
exception is a page people scan *for the label*, such as a spec sheet or
settings summary. There the label is darker and the value one step lighter,
but both stay readable.

**H5. Separate visual hierarchy from document hierarchy.** Pick the tag for
meaning and the style for the role. A card or panel title is usually a label
for its content, so it should be small and strong, not a big heading.

**H6. Balance weight with contrast.** Solid icons are heavy, so an icon beside
text takes a softer colour than the text. A faint line that needs more presence
gets thicker, not darker.

**H7. Style actions by importance, not meaning.** Each view has one primary
action, a solid high-contrast button. Secondary actions are an outline or
low-contrast button, and tertiary actions are styled as links. A destructive
action isn't automatically big and red. On the page it is secondary or
tertiary, and it becomes the red primary inside the confirmation step.

## 3. Layout and spacing

**L1. Start with too much space, then take it away.** Space added until
something stops looking cramped is the minimum, not the right amount. Dense
layouts are a deliberate choice (data tables, calendars), never the default.

**L2. Spacing comes from the scale.** No one-off values (`p-[13px]`). If a step
isn't enough, use the next step. Steps that look the same mean you're at the
wrong end of the scale. Neighbouring values should differ by about 25% or more.

**L3. Leave more space around a group than inside it.** Spacing is how people
tell what belongs together. A label sits nearer its own input than the field
above it. A heading sits nearer its content than the section before it. Space
between list items is larger than the space between a wrapped item's lines.

**L4. Don't fill the screen.** Give each element the width its content needs,
capped with a max width rather than a percentage column. Nothing becomes full
width just because the nav is. A sidebar gets a fixed width suited to its
content, and the main area flexes.

**L5. Split wide space instead of stretching into it.** If a narrow form looks
lost on a wide screen, move its help text into a second column at large widths.
Don't widen the inputs.

**L6. Design for the phone first, and let sizes scale independently.** Big
things shrink faster than small ones: a heading may drop two steps on a phone
while body text stays the same. Large buttons get more generous padding and
small ones tighter padding, not the same proportions. Nothing may scroll
sideways at 320px.

## 4. Text

**T1. Font sizes come from the type scale.** No one-off sizes (`text-[10px]`).
Set a floor, usually about 12px, for anything a person must read. To make text
secondary, lower its colour, not its size. Define sizes in px or rem, never em,
because nested em values land off the scale.

**T2. Keep lines between 45 and 75 characters.** Paragraphs get a measure cap
(`max-w-prose`, about 20 to 35em) even when the column around them is wider.

**T3. Line height falls as size rises.** Body text sits at about 1.5 to 1.6,
headings tighter, and large display text near 1.1. Long lines need more line
height than short ones.

**T4. Align mixed sizes on the baseline.** A large title with small actions
beside it uses baseline alignment (`items-baseline`), not centring.

**T5. Left-align anything longer than two or three lines.** Centre only short,
standalone text such as headings, empty states or a one-line intro. If one block
in a centred group runs long, shorten the copy.

**T6. Right-align numbers in columns, with tabular figures** (`tabular-nums`),
so the digits line up.

**T7. Not every link needs a colour.** A link inside prose looks like a link. In
link-heavy UI such as nav, lists and cards, weight or a darker colour is enough.
Ancillary links can show their underline only on hover.

**T8. Change letter spacing only for capitals and large headings.** Use all
caps only for short labels, and always add tracking. A large heading set in a
UI font can be tightened slightly. Never track body text.

## 5. Colour

**C1. Colours come from the tokens.** No raw hex in views, no framework default
palette beside the project's own, and no shades made on the fly with lighten,
darken or mixing functions. A missing shade is a `DESIGN.md` change, made once
and then reused. A complete palette has 8 to 10 greys and 5 to 10 shades of each
primary and accent colour. Emails are the exception: their clients need inline
values.

**C2. Don't fade text with opacity.** Translucent text (`text-white/70`,
`opacity-60`) looks disabled, and on an image the background shows through.
Pick a solid token instead. For secondary text on a dark or coloured surface,
use a hand-picked tone of the surface's own hue that still meets contrast.
Show a disabled state with a dimmed surface token, not opacity.

**C3. No grey text on a coloured background.** Grey works on white because it
lowers contrast, but on a tint it just looks dirty. Use a tone of the
background's own hue.

**C4. Meet contrast without shouting.** Body text needs 4.5:1, while large text
and control boundaries need 3:1. If white text needs a background so dark that
it grabs the eye, flip it: dark text on a light tint of the same colour.

**C5. Never use colour alone.** A status has a word, and a trend has a sign or
an arrow. Chart series differ in lightness as well as hue.

**C6. Spend accent colour sparingly so it keeps its meaning.** On a screen where
everything is accented, nothing is.

**C7. Saturate the extremes.** Very light and very dark shades look washed out
at the same saturation, so give them more. Greys can lean warm or cool with a
little saturation, but keep that lean the same across the whole scale. These
rules are for whoever builds the palette in `DESIGN.md`, not for one-off fixes.

## 6. Depth

**D1. Light comes from above, and lighter feels closer.** A raised surface is
lighter than the page, and an inset one (an input, a well) is darker. A raised
button can have a slightly lighter top edge and a small, sharp shadow beneath
it.

**D2. A shadow says how high something sits.** Choose a shadow by elevation,
from a fixed set of about five: small for resting cards and buttons, medium for
dropdowns and popovers, large for modals. Higher elements get softer shadows,
and the tight dark part of a two-part shadow fades out as elevation grows.
Shadows can respond to interaction: a dragged item rises and a pressed button
flattens.

**D3. Use fewer borders.** To separate two things, try more space first, then a
background shift, then a shadow. A line comes last. If an element has both a
background change and a border, drop the border.

**D4. Overlap to make layers.** A card that straddles the edge between two
backgrounds, or an avatar that breaks out of its card, adds depth without any
effect. Overlapping images need a gap in the page colour between them.

## 7. Images

**I1. Use real, good photos.** Placeholder images never get swapped later.

**I2. Control the shape of uploaded images.** Put them in fixed aspect boxes with
cover cropping (`aspect-[4/3] object-cover`), never at their intrinsic ratio in
a grid. When a pale image bleeds into a pale page, use a faint inset shadow or
translucent inner ring, not a border, which clashes with the photo.

**I3. Text on a photo needs steady contrast.** Even out the photo with an
overlay, a lower-contrast or colourised version, or a soft glow behind the text.
Never set bare text on a raw photo.

**I4. Everything has an intended size.** Show icons at the size they were drawn
for. For more presence, put the icon inside a tinted shape rather than scaling
it up. Don't shrink full screenshots: crop to the part that matters, capture a
narrower layout, or draw a simplified version. Redraw a logo for favicon size.

## 8. Finishing touches

**F1. Empty states are first impressions.** Say what will appear here and give
one clear next step. Hide tabs, filters and sorting that can't do anything yet.

**F2. Improve the defaults before adding anything.** Brand-coloured checkboxes
and radios (`accent-color`), icons in place of bullets, and pull quotes made
into visual elements all help. A single choice that matters works better as
selectable cards than as a stack of radios.

**F3. Accent borders, sparingly.** A short coloured bar on an active nav item,
the leading edge of an alert, or the top of a card adds character for almost
nothing.

**F4. Decorate backgrounds quietly.** A section can take a change of colour, a
gradient between two hues no more than about 30° apart, or a low-contrast
pattern or shape. Content always stays readable over it.

**F5. Rethink the component, not just its styles.** A table column that isn't
sortable can merge into its neighbour as a second, muted line (a name over an
email). A dropdown can have sections, or a short description under each item.

**F6. Keep the personality consistent.** Use one radius family, never mixing
square and rounded corners in one component. Use one voice in the copy: the
words shape the feel as much as the colour does.

## Checks

These commands find likely breaches in a Tailwind project. Adjust the paths and
patterns for other stacks. Run them across the whole app before a pass, to
judge the system (S4), and on the files you touched after it. A hit isn't
automatically wrong, but each one needs a reason (S2).

```bash
# S4: the most repeated one-off values, counted without breakpoint or state
# prefixes (md:, hover:). Each one near the top is likely a step the system
# is missing.
grep -rhoE '\b[a-z0-9-]+-\[[^]]+\]' app/views | sort | uniq -c | sort -rn | head -20

# S2: inline styles, outside emails
grep -rnE 'style="' app/views | grep -v mailer

# S2: arbitrary colours
grep -rnE '\b(bg|text|border|ring|fill|stroke)-\[#' app/views

# T1: font sizes off the scale
grep -rnE 'text-\[[0-9.]+(px|rem|em)\]' app/views

# L2: spacing off the scale
grep -rnE '\b(p|px|py|pt|pb|pl|pr|m|mx|my|mt|mb|ml|mr|gap|space-[xy])-\[[0-9.]+(px|rem)\]' app/views

# C1: raw hex in views, outside emails. A hex value never follows a letter,
# digit or arrow, which keeps out Stimulus actions such as list#add.
grep -rnE '(^|[^[:alnum:]_>-])#([0-9A-Fa-f]{3}){1,2}\b' app/views | grep -v mailer

# C2: text faded with opacity, on any colour, or the opacity utility
grep -rnE '\btext-[a-z0-9-]+/[0-9]+\b|\bopacity-[0-9]{1,2}\b' app/views

# H2: weights below regular
grep -rnE '\bfont-(thin|extralight|light)\b' app/views
```
