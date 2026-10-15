# Design

Projection receives the complete registry descriptor array, validates unique SpaceIDs/storeIDs/locations, and requires exact descriptor membership or registered SpaceID for lookup. It gives no authority. LocalBooks uses RegistryRead.books; export creation uses the full published Session.books without filtering selected sources. Hidden prepared-file labels use immutable original archive.books order, never a filtered current registry. Visible names remain unchanged. Missing/foreign/duplicate descriptors fail closed.

Root owns export creation disabled-state and outcome copy; label-only edits must preserve those changes. Existing captured artifact models do not retain original registry names, so visible retained-name drift is reported separately rather than inventing historical names.

Validation uses real two-private-restore registry construction and selection, EN/RU resource text, wrong descriptor tests, and an additive native actual backup/restore/hidden selection fixture. Public label tests grant no execution authority and do not substitute for native render acceptance.
