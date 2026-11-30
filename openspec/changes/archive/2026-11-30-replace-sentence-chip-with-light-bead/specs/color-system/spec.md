## ADDED Requirements

### Requirement: Chip light contrast

The token source SHALL store the peak alpha values of the chip light: the trail, the focus spot, and the flat fill. The lit color of a category SHALL be its dark appearance value. The token gate SHALL fail when the label color on the lit color at these peak values, on a surface of the mode, is below the text floor of that mode, or when the dark value of a category is not lighter than its light value.

#### Scenario: A chip light that is too strong

- **WHEN** an edit raises the dark trail value so that the white label on the Groceries light has less than 4.5:1 on a dark surface
- **THEN** the token gate fails and names the category, the surface, and the measured contrast

#### Scenario: A palette without a lighter dark value

- **WHEN** an edit makes the dark value of a category darker than its light value
- **THEN** the token gate fails and names the category

## MODIFIED Requirements

### Requirement: Category identity separation

Each category SHALL have one identity color per appearance and contrast mode, taken only from the validated set. A category color SHALL differ from each status color by at least 0.07 and from each chromatic palette tint by at least 0.04 in OKLab. Two category hues SHALL differ by at least 25 degrees in every mode. Under normal vision and simulated protanopia, deuteranopia, and tritanopia, any two category colors, Uncategorized included, SHALL differ by at least 0.035. Category text SHALL use the label color.

#### Scenario: Categories that are too similar

- **WHEN** a category color edit reduces the simulated deuteranopia distance of a pair below 0.035
- **THEN** the token gate fails and names both categories and the measured distance

#### Scenario: Category chip text

- **WHEN** a summary chip shows a category
- **THEN** the bead uses the category color, the glyph on it uses the on-identity color, and the chip text uses the label color
