## MODIFIED Requirements

### Requirement: Chip light contrast

The token source SHALL store the peak alpha values of the chip light: the trail and the flat fill. The lit color of a category SHALL be its dark appearance value. The token gate SHALL fail when the label color on the lit color at these peak values, on a surface of the mode, is below the text floor of that mode, or when the dark value of a category is not lighter than its light value.

#### Scenario: A chip light that is too strong

- **WHEN** an edit raises the dark trail value so that the white label on the Groceries light has less than 4.5:1 on a dark surface
- **THEN** the token gate fails and names the category, the surface, and the measured contrast

#### Scenario: A palette without a lighter dark value

- **WHEN** an edit makes the dark value of a category darker than its light value
- **THEN** the token gate fails and names the category
