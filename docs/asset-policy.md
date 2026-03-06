# Image compression policy (AVIF)

All images included in plugin packages must be converted to AVIF at **CRF 48**.

This policy is enforced during staging (`scripts/stage.sh`) for each plugin subproject.

Reference command:

```bash
ffmpeg -nostdin -i input.png \
  -c:v libaom-av1 -still-picture 1 -crf 48 -b:v 0 -preset slower \
  -pix_fmt yuv444p12le -row-mt 1 -tile-rows 1 -tile-columns 2 \
  -y output.avif
```

After conversion:

- Replace `.png/.jpg/.jpeg/.webp` references in Markdown with `.avif`.
- Remove the original files to keep packages small.
