## ADDED Requirements

### Requirement: CSV delivery for a book
Both CSV delivery paths SHALL check the export permission of the selected book before releasing its records. Monthly files SHALL have distinct paths for distinct books.

#### Scenario: CSV export permission
- **WHEN** a viewer or editor requests a CSV through Shortcuts or the spreadsheet page
- **THEN** the app refuses delivery. An owner can export the same records.

#### Scenario: Distinct monthly files
- **WHEN** two books with the same display name and UUID prefix deliver a CSV for the same month to one folder
- **THEN** each book keeps its own file. Another delivery from the same book updates that book's file.
