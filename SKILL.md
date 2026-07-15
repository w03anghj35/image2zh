---
name: "image2zh"
description: "Use a local GPT Image 2 compatible image API helper for image generation and image edits from Codex or opencode. Trigger when the user asks for gpt-image-2, image2, image generation, image editing, text-to-image, opencode-image, opencode desktop image generation, or /v1/images/generations and /v1/images/edits through a configured OpenAI-compatible endpoint."
---

# image2zh

This skill lets Codex and opencode generate images through a GPT Image 2 compatible API endpoint. Codex can also edit images through the bundled `gpt-image-2` script.

Use the bundled helper scripts instead of calling the text Responses API with an image model.

- `POST /v1/images/generations`
- `POST /v1/images/edits`

## Files

- PowerShell: `scripts/gpt-image-2.ps1`
- Windows CMD wrapper: `scripts/gpt-image-2.cmd`
- opencode PowerShell command: `scripts/opencode-image.ps1`
- opencode installer: `scripts/install-opencode-image.ps1`
- Default output directory: `$CODEX_HOME/generated_images` or `~/.codex/generated_images`

## Configuration

Default values:

- Base URL: `http://127.0.0.1:15721/v1`
- Model: `gpt-image-2`

Environment variables, in priority order:

1. `CODEX_GPT_IMAGE_BASE_URL`
2. `CODEX_GPT_IMAGE_API_KEY`
3. `OPENCODE_IMAGE_BASE_URL`
4. `OPENCODE_IMAGE_API_KEY`
5. `OPENAI_API_KEY`
6. localhost endpoints can use the placeholder token `PROXY_MANAGED`

Set a custom Base URL:

```powershell
setx CODEX_GPT_IMAGE_BASE_URL "http://127.0.0.1:15721/v1"
```

Set an API key when your endpoint requires one:

```powershell
setx CODEX_GPT_IMAGE_API_KEY "your-api-key"
```

For opencode desktop, these aliases are also supported:

```powershell
setx OPENCODE_IMAGE_BASE_URL "https://your-endpoint.example/v1"
setx OPENCODE_IMAGE_API_KEY "your-api-key"
```

## Generate

From the installed skill directory:

```powershell
.\scripts\gpt-image-2.cmd -Prompt "A clean product photo of a white ceramic mug, soft studio light" -Size 1024x1024
```

## opencode Desktop

Install the command once:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "$HOME\.codex\skills\image2zh\scripts\install-opencode-image.ps1"
```

Then fully restart opencode desktop and run:

```powershell
opencode-image "A clean product photo of a white ceramic mug, soft studio light" "D:\Pictures\mug.png"
```

Do not configure `gpt-image-2` as the opencode main chat model. Keep a text/code model as `model` and `small_model`; use `opencode-image` only for image generation.

## Edit

```powershell
.\scripts\gpt-image-2.cmd -Mode edit -Image "C:\path\input.png" -Prompt "Change the background to a snowy mountain"
```

With a mask:

```powershell
.\scripts\gpt-image-2.cmd -Mode edit -Image "C:\path\input.png" -Mask "C:\path\mask.png" -Prompt "Only edit the masked area"
```

## Options

- `-Prompt`
- `-Mode generate|edit`
- `-Image`
- `-Mask`
- `-Model`
- `-BaseUrl`
- `-ApiKey`
- `-Size`
- `-Quality`
- `-N`
- `-ResponseFormat`
- `-OutputDir`

Some proxy endpoints do not support `quality=auto` or `response_format`. Disable those fields when needed:

```powershell
.\scripts\gpt-image-2.cmd -Prompt "test image" -Quality "" -ResponseFormat ""
```

## Troubleshooting

- If you see an error saying the image model cannot be used with Codex text responses, use this skill's script. Image generation must call `/images/generations` or `/images/edits`.
- If you see `401`, set `CODEX_GPT_IMAGE_API_KEY` or pass `-ApiKey`.
- If opencode says `Prompt is required`, it is probably using the image model as a chat model. Switch opencode back to a text model and run `opencode-image`.
- If opencode cannot find `opencode-image`, run `scripts/install-opencode-image.ps1`, then restart opencode desktop.
- If the API returns a URL but image download fails, check the generated `.response.json` and `.url.txt` files in the output directory.

## Reply Format

After generation, tell the user the absolute path of the output file. If a PNG file was saved, show it with Markdown:

```markdown
![generated image](C:\path\to\generated.png)
```
