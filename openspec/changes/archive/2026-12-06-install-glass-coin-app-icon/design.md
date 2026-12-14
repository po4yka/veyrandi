## Context

The `application-icon` capability lets the owner select an artwork that is free in subject. The owner selected the glass coin with a dollar sign on 2026-12-05, after a series of rendered comparisons in the six native appearances. The iOS target and the Mac target both name the icon document in `project.yml`.

## Decisions

Name the document `App/VeyrandiCoin.icon`. The name states the subject, as `VeyrandiNorn04` did, and leaves a clear name for a later variant.

Keep one document for both targets, with the platform list of the former document. The Mac target used the iOS document before; `ictool` renders the new document for macOS with no error.

Build the document from vector layers (SVG): threads, coin body, rim, and sign, each in a light, a dark, and a monochrome drawing. The monochrome drawings serve the clear and the tinted appearances, because Icon Composer shows one layer set for both. The background is a fill of the document, not a layer. The light and the dark coin body are the only glass layers, and the native specular highlight of each group is off, because the layers carry their own light.

Remove the two requirements that name parts of the Norn portrait. Their subject is no longer in the repository, so no check can observe them. The seam rule of `Native icon appearances` stays and applies to the coin.

Do not add the alternate icon here. The rule `one-app-icon` and the text "One icon in the first release" stay in force until the change that adds the choice of an icon.

## Risks / Trade-offs

The clear and the tinted appearances share one sign tone. A tone that is quiet in the clear appearances is weak at 60 px in the tinted dark appearance. The selected tone is between the two; the evidence records the result.

The generator of the layers is not in the repository. The icon document is the editable source: Icon Composer opens it, and each layer is a plain SVG file.
