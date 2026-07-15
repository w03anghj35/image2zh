# image2zh

Codex skill for GPT Image 2 compatible image generation and image editing.

This repository is intentionally small: it contains one installable Codex skill plus helper scripts that call OpenAI-compatible image endpoints directly.

## Install

Install this repository as a Codex skill from:

```text
https://github.com/w03anghj35/image2zh
```

After installation, ask Codex to use `image2zh` or `gpt-image-2` for image generation/editing.

## Requirements

- Windows PowerShell
- `curl.exe` for image edit requests
- A GPT Image 2 compatible endpoint

Default endpoint:

```text
http://127.0.0.1:15721/v1
```

Default model:

```text
gpt-image-2
```

## Configure

For a local proxy that manages authentication, no key is usually needed.

For a remote endpoint:

```powershell
setx CODEX_GPT_IMAGE_BASE_URL "https://your-endpoint.example/v1"
setx CODEX_GPT_IMAGE_API_KEY "your-api-key"
```

You can also use `OPENAI_API_KEY` when your endpoint accepts it.

## Generate an Image

```powershell
.\scripts\gpt-image-2.cmd -Prompt "A clean product photo of a white ceramic mug, soft studio light" -Size 1024x1024
```

## Edit an Image

```powershell
.\scripts\gpt-image-2.cmd -Mode edit -Image "C:\path\input.png" -Prompt "Change the background to a snowy mountain"
```

## Output

Images are saved to:

```text
$CODEX_HOME/generated_images
```

If `CODEX_HOME` is not set, the fallback is:

```text
~/.codex/generated_images
```

Each run also saves the raw JSON response next to the output image.

## Notes

Do not configure `gpt-image-2` as the main Codex text model. This skill calls:

- `/v1/images/generations`
- `/v1/images/edits`

That is why it works with image models that are not valid text response models.
