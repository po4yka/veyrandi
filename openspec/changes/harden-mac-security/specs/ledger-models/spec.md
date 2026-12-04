## ADDED Requirements

### Requirement: Store files hold file protection on the Mac

On a Mac volume that supports file protection, each store file of a book, with its write-ahead log and shared memory files, and each book folder SHALL hold a file protection class other than none. The app SHALL repair a file that has no class when it opens the store and SHALL fail the open when the class cannot be set. On a volume that does not support file protection the app SHALL open the store with no class.

#### Scenario: Store file with no class

- **WHEN** the Mac app opens a book whose store file has no protection class on a volume that supports file protection
- **THEN** the store file holds a protection class after the open

#### Scenario: Volume without file protection

- **WHEN** the book is on a volume that does not support file protection
- **THEN** the app opens the book
