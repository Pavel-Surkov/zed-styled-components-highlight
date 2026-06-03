# styled-components Highlight for Zed (no-TSX)

CSS syntax highlighting inside [styled-components](https://styled-components.com/) tagged template literals for the [Zed](https://zed.dev) editor — including the typed-props forms (`styled.div<Props>`) that Zed's built-in queries miss.

Out of the box, Zed highlights the CSS in a plain `` styled.div`...` `` but drops it the moment you add a generic type argument. This extension fixes that, so the CSS in your styled-components stays highlighted regardless of how the component is typed.

> [!IMPORTANT]
> This is the **no-TSX** variant. It re-registers only TypeScript and JavaScript, leaving `.tsx` to Zed's built-in handling so `tailwindcss-language-server` IntelliSense keeps working in `.tsx` files. Write your styled-components in `.ts` files to get the CSS highlighting. If you also want highlighting in `.tsx` (at the cost of Tailwind IntelliSense there), use the `main` branch.

## Features

- CSS highlighting inside `styled.*`, `styled(Component)`, `css`, `keyframes`, and `createGlobalStyle` templates.
- Full support for **typed props**, including the forms the built-in grammar mis-parses:
    - `` styled.div<Props>`...` `` and `` styled.div<{ $active: boolean }>`...` ``
    - `` styled(Base)<Props>`...` ``
    - `` styled.div.attrs<Props>(...)`...` `` and `.attrs` / `.withConfig` chains
- Interpolations no longer break highlighting — `` `transition: ${fn};` `` and nested rules below it stay fully highlighted.
- Works in TypeScript (`.ts`, `.cts`, `.mts`) and JavaScript (`.js`, `.jsx`, `.mjs`, `.cjs`). `.tsx` is intentionally left to Zed's built-in handling.
- Keeps every other built-in injection (HTML/SQL/GraphQL tagged templates, JSDoc, Angular component templates, `/* css */` comment tags, etc.) — nothing from Zed's defaults is lost.

## Requirements

|     | Version            |
| --- | ------------------ |
| Zed | **1.2.6 or newer** |

The extension was developed and tested against Zed **1.2.6**, and `extension.toml` declares `min_zed_version = "1.2.6"` so older releases won't install it. Because it vendors Zed's own `config.toml` / `highlights.scm` and pins the tree-sitter grammar to the revision that Zed line builds, staying on a recent Zed release keeps highlighting consistent with the editor.

> [!NOTE]
> Newer Zed versions generally work, but the vendored queries are synced to the 1.2.6 line. If a future Zed release changes the bundled TypeScript grammar or its query node names, re-sync the vendored files (see [Development](#development)).

## Install

### From the Zed extensions registry

Open the command palette and run `zed: extensions`, then search for **styled-components Highlight** and install it.

### As a dev extension

Clone the repo and install it locally:

```sh
git clone https://github.com/Pavel-Surkov/zed-styled-components.git
```

In Zed, run `zed: install dev extension` from the command palette and select the cloned directory. Zed fetches and builds the pinned tree-sitter grammar on first install.

> [!NOTE]
> This extension re-registers the TypeScript and JavaScript languages. Disable any other extension that does the same to avoid conflicts.

## Usage

Just write styled-components as usual — the CSS is highlighted automatically:

```ts
interface Props {
	$color: string;
}

export const Track = styled.div<Props>`
	flex: 1;
	width: 100%;
	color: ${(p) => p.$color};

	display: grid;

	& img {
		width: 100px;
	}
`;
```

`css`, `keyframes`, and `createGlobalStyle` work the same way:

```ts
const fadeIn = keyframes`
  from { opacity: 0; }
  to   { opacity: 1; }
`;

const GlobalStyle = createGlobalStyle`
  body { margin: 0; }
`;
```

After updating the extension, run `zed: reload extensions` and reopen the file to pick up the new queries.

## How it works

Zed has no additive cross-extension grammar injection (unlike VS Code's TextMate `injectTo`), so the only way to add an injection to a built-in language is to re-register that language with its own query set. This extension ships:

- The verbatim Zed `config.toml` and `highlights.scm` for TypeScript / JavaScript.
- A custom `injections.scm` that adds the styled-components CSS patterns the built-ins miss.

The grammar is pinned to the exact [`zed-industries/tree-sitter-typescript`](https://github.com/zed-industries/tree-sitter-typescript) revision Zed itself builds, so highlighting stays consistent with the editor.

The injection covers two distinct ways the grammar parses a typed tag:

| Source                                 | How it parses                            |
| -------------------------------------- | ---------------------------------------- |
| `` styled.div`...` ``                  | `call_expression`                        |
| `` styled.div<{ $a: boolean }>`...` `` | `call_expression` (via error recovery)   |
| `` styled.div<Props>`...` ``           | a comparison chain (`binary_expression`) |

A dedicated rule matches each shape, and `injection.combined` joins every fragment of an interpolated template into a single CSS parse so a split declaration can't poison the rest of the block.

> [!NOTE]
> With combined injection, the interpolated _value_ is elided inside the CSS parse (e.g. `transition: ${fn};` is seen as `transition:;`). That single declaration may look slightly off, but highlighting for everything around it is preserved — the same trade-off other styled-components injections make.

## Development

Validate query changes against the pinned grammar before publishing:

```sh
npm i tree-sitter-cli@0.25 "github:zed-industries/tree-sitter-typescript#<rev>"
cd node_modules/tree-sitter-typescript/typescript
tree-sitter query <path-to>/languages/typescript/injections.scm <sample.ts>
```

Confirm every styled-components form produces an `injection.content` capture and that there are no false positives (e.g. a `styledHelper` identifier). When bumping the grammar revision in `extension.toml`, also re-sync the vendored `config.toml` and `highlights.scm` from the matching Zed sources.

## Built with

This extension — including the injection queries, the tree-sitter parse analysis behind the typed-props fix, and this documentation — was built with [Claude](https://www.anthropic.com/claude) via [Claude Code](https://www.anthropic.com/claude-code).
