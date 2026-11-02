# Design

## Observed boundary

CI39482273595 attempt1 at Main18027 fails ShellSheetTests/testRussianManualChooserTextStaysInsideTheSheetAtTheLargestTextSize with •вручную instead of вручную in dark portrait. Original PNG F0BEE718-57C0-4D87-988E-47BCEF41C29F shows a complete keyboard icon and complete title. AX/image attachment1B7F6D9A records285.5x63.5 points, scale2 and570x126 raw pixels; projected AX is571x127. Attachment7D4109CB measures display-normalized visible ROI x0.18038528896672504, width0.819614711033275. OCR attachment84B799D6 retains the extra bullet. This supports a bounded recognition-input hypothesis; it does not establish an SDK cause or a passing crop.

## Decision

Keep the current native identity, measured title/icon/viewport region, original window/target PNG and full AX, original canvas opacity and light/dark floors, and exact complete-phrase reading. Add one pure ShellTextReading helper that receives the already computed normalized lower-left display ROI, actual raw CGImage width/height and CGImagePropertyOrientation. For up/down use raw width/height as display dimensions; for left/right swap display dimensions. Convert to top-left display coordinates, take ceiling at leading edges and floor at trailing edges so only complete native pixels inside the ROI are retained, then map the rectangle to raw cardinal coordinates. Require finite positive integer raster dimensions, a finite positive ROI wholly inside the unit square, supported nonmirrored cardinal orientation and a nonempty contained raw crop. Do not widen or clamp an invalid region.

Use CGImage.cropping(to:) once with that integral raw rectangle. Preserve its raw pixels; do not draw, resample or rotate them. Map native UIImage cardinal orientation explicitly to CGImagePropertyOrientation and give the cropped CGImage plus that orientation to VNImageRequestHandler. Recognize the complete crop rather than apply the original soft ROI a second time. Keep the expected phrase out of recognition configuration: no customWords, dot stripping, fuzzy text, font cap, increased tolerance, pose skip or expected-text OCR input.

Attach both the unchanged original capture and a clearly named derived native ROI pixel crop, with normalized region, raw raster dimensions, raw crop rectangle, output dimensions and orientation. A derived crop cannot be credited as the original screenshot. Unsupported mirrored/unknown orientation or failed crop throws a test failure. Native phrase equality and every original geometry/canvas check still decide acceptance.

## Documentation basis

Official Apple Vision documents init(cgImage:orientation:options:) as accepting the input image orientation. Official Core Graphics documents cropping(to:) in raw image pixel coordinates, with integral expansion and boundary intersection. The helper supplies a contained integral rectangle before that call so implicit expansion/intersection cannot admit excluded pixels or turn invalid geometry into passing input.

Sources retrieved through Context7: https://developer.apple.com/documentation/vision/vnimagerequesthandler/init(cgimage:orientation:options:)-63ojm and https://developer.apple.com/documentation/coregraphics/cgimage/cropping(to:).

## Qualification and limits

The original hosted failure is the public RED boundary; no new failing compiler or math result is invented. Run the shared ShellTextReadingTests suite through build-gate after the active owned native producer closes. Static format/lint can run beforehand. Native current-source iPad Russian largest full selector must then pass unchanged full-phrase equality in all original poses/appearances with original screenshots, strict inventory and SDK warnings empty. A correct crop mapping alone does not prove Vision output or native acceptance. Full source checks and analysis remain required for integration.
