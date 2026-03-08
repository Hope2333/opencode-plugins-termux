#!/data/data/com.termux/files/usr/bin/python3
from __future__ import annotations

import re
import sys
from dataclasses import dataclass
from pathlib import Path


TERMUX_PREFIX = '/data/data/com.termux/files/usr'


class PatchError(RuntimeError):
    pass


@dataclass
class PatchTarget:
    name: str
    candidates: list[str]
    search_roots: list[str]


def resolve_target(root: Path, target: PatchTarget) -> tuple[Path, str]:
    direct = [root / candidate for candidate in target.candidates if (root / candidate).is_file()]
    if len(direct) == 1:
        return direct[0], 'applied'
    if len(direct) > 1:
        raise PatchError(f'{target.name}: multiple direct matches: {direct}')

    basename = Path(target.candidates[0]).name
    matches: list[Path] = []
    for search_root in target.search_roots:
        base = root / search_root
        if not base.exists():
            continue
        matches.extend(path for path in base.rglob(basename) if path.is_file())
    unique = sorted({path.resolve() for path in matches})
    if len(unique) == 1:
        return unique[0], 'fallback-applied'
    if len(unique) > 1:
        raise PatchError(f'{target.name}: ambiguous fallback matches: {unique}')
    raise PatchError(f'{target.name}: no target found; checked {target.candidates} and {target.search_roots}')


def replace_once(text: str, old: str, new: str, *, label: str) -> str:
    if new in text:
        return text
    if old not in text:
        raise PatchError(f'{label}: anchor not found')
    return text.replace(old, new, 1)


def replace_regex(text: str, pattern: str, replacement: str, *, label: str) -> str:
    if replacement in text:
        return text
    updated, count = re.subn(pattern, replacement, text, count=1, flags=re.S)
    if count != 1:
        raise PatchError(f'{label}: regex anchor not found')
    return updated


def patch_system_binary(path: Path) -> None:
    text = path.read_text()
    text = replace_once(
        text,
        'const WINDOWS_EXECUTABLE_EXTS = [".exe", ".cmd", ".bat", ".ps1"]\n',
        'const WINDOWS_EXECUTABLE_EXTS = [".exe", ".cmd", ".bat", ".ps1"]\nconst TERMUX_PREFIX = process.env.PREFIX ?? "/data/data/com.termux/files/usr"\n',
        label='system-binary:termux-prefix',
    )
    text = replace_once(
        text,
        '    case "linux":\n      return [\n',
        '    case "linux":\n      return [\n        join(TERMUX_PREFIX, "bin", "opencode"),\n',
        label='system-binary:linux-paths',
    )
    text = replace_regex(
        text,
        r'export async function findOpenCodeBinary\(\): Promise<OpenCodeBinaryInfo \| null> \{.*?\n\}',
        '''export async function findOpenCodeBinary(): Promise<OpenCodeBinaryInfo | null> {
  for (const binary of OPENCODE_BINARIES) {
    const path = Bun.which(binary)
    if (path) {
      return { binary, path }
    }

    const termuxPath = join(TERMUX_PREFIX, "bin", binary)
    if (existsSync(termuxPath)) {
      return { binary, path: termuxPath }
    }

    try {
      const lookup = getBinaryLookupCommand(process.platform)
      const proc = spawnWithWindowsHide([lookup, binary], { stdout: "pipe", stderr: "pipe" })
      const output = await new Response(proc.stdout).text()
      await proc.exited
      if (proc.exitCode === 0) {
        const resolved = selectBinaryPath(parseBinaryPaths(output), process.platform)
        if (resolved) {
          return { binary, path: resolved }
        }
      }
    } catch {
      // fall through to desktop detection
    }
  }

  return findDesktopBinary()
}''',
        label='system-binary:findOpenCodeBinary',
    )
    path.write_text(text)


def patch_dependencies(path: Path) -> None:
    text = path.read_text()
    text = replace_once(
        text,
        'import { spawnWithWindowsHide } from "../../../shared/spawn-with-windows-hide"\n',
        'import { spawnWithWindowsHide } from "../../../shared/spawn-with-windows-hide"\n\nconst TERMUX_PREFIX = process.env.PREFIX ?? "/data/data/com.termux/files/usr"\n',
        label='dependencies:termux-prefix',
    )
    text = replace_regex(
        text,
        r'async function checkBinaryExists\(binary: string\): Promise<\{ exists: boolean; path: string \| null \}> \{.*?\n\}',
        '''async function checkBinaryExists(binary: string): Promise<{ exists: boolean; path: string | null }> {
  try {
    const path = Bun.which(binary)
    if (path) {
      return { exists: true, path }
    }
  } catch {
    // intentionally empty - binary not found
  }

  const termuxPath = join(TERMUX_PREFIX, "bin", binary)
  if (existsSync(termuxPath)) {
    return { exists: true, path: termuxPath }
  }

  try {
    const proc = spawnWithWindowsHide([process.platform === "win32" ? "where" : "which", binary], {
      stdout: "pipe",
      stderr: "pipe",
    })
    const output = await new Response(proc.stdout).text()
    await proc.exited
    if (proc.exitCode === 0) {
      const resolved = output
        .split(/\r?\n/)
        .map((line) => line.trim())
        .find((line) => line.length > 0) ?? null
      if (resolved) {
        return { exists: true, path: resolved }
      }
    }
  } catch {
    // intentionally empty - binary not found
  }
  return { exists: false, path: null }
}''',
        label='dependencies:checkBinaryExists',
    )
    text = replace_regex(
        text,
        r'export async function checkAstGrepNapi\(\): Promise<DependencyInfo> \{.*?\n\}',
        '''export async function checkAstGrepNapi(): Promise<DependencyInfo> {
  // Try dynamic import first (works in bunx temporary environments)
  try {
    await import("@ast-grep/napi")
    return {
      name: "AST-Grep NAPI",
      required: false,
      installed: true,
      version: null,
      path: null,
    }
  } catch {
    try {
      const require = createRequire(import.meta.url)
      const pkgPath = require.resolve("@ast-grep/napi/package.json")
      return {
        name: "AST-Grep NAPI",
        required: false,
        installed: true,
        version: null,
        path: dirname(pkgPath),
      }
    } catch {
      // continue to path probing
    }

    const { existsSync } = await import("fs")
    const { join } = await import("path")
    const { homedir } = await import("os")

    const pathsToCheck = [
      join(homedir(), ".config", "opencode", "node_modules", "@ast-grep", "napi"),
      join(process.cwd(), "node_modules", "@ast-grep", "napi"),
    ]

    for (const napiPath of pathsToCheck) {
      if (existsSync(napiPath)) {
        return {
          name: "AST-Grep NAPI",
          required: false,
          installed: true,
          version: null,
          path: napiPath,
        }
      }
    }

    return {
      name: "AST-Grep NAPI",
      required: false,
      installed: false,
      version: null,
      path: null,
      installHint: "Will use CLI fallback if available",
    }
  }
}''',
        label='dependencies:checkAstGrepNapi',
    )
    path.write_text(text)


def patch_config(path: Path) -> None:
    text = path.read_text()
    text = replace_once(
        text,
        'interface ConfigValidationResult {\n  exists: boolean\n  path: string | null\n  valid: boolean\n  config: OmoConfig | null\n  errors: string[]\n}\n',
        'interface ConfigValidationResult {\n  exists: boolean\n  path: string | null\n  valid: boolean\n  config: OmoConfig | null\n  errors: string[]\n}\n\ninterface OpenCodeConfigShape {\n  provider?: Record<string, unknown>\n}\n',
        label='config:shape-interface',
    )
    text = replace_once(
        text,
        '  const resolution = getModelResolutionInfoWithOverrides(config)\n',
        '  const resolution = getModelResolutionInfoWithOverrides(config)\n  const configuredProviders = loadConfiguredProviderNames()\n',
        label='config:configured-providers-line',
    )
    text = replace_once(
        text,
        '    const providerSet = new Set(availableModels.providers)\n',
        '    const providerSet = new Set([...availableModels.providers, ...configuredProviders])\n',
        label='config:provider-set',
    )
    text = replace_once(
        text,
        'function collectModelResolutionIssues(config: OmoConfig): DoctorIssue[] {\n',
        '''function loadConfiguredProviderNames(): string[] {
  const configBases = [
    join(process.cwd(), "opencode"),
    join(process.cwd(), ".opencode", "opencode"),
    join(getOpenCodeConfigDir({ binary: "opencode" }), "opencode"),
  ]
  const providers = new Set<string>()

  for (const base of configBases) {
    const detected = detectConfigFile(base)
    if (detected.format === "none") continue
    try {
      const content = readFileSync(detected.path, "utf-8")
      const parsed = parseJsonc<OpenCodeConfigShape>(content)
      for (const provider of Object.keys(parsed.provider ?? {})) {
        if (provider) providers.add(provider)
      }
    } catch {
      // ignore invalid OpenCode config during provider hint detection
    }
  }

  return [...providers]
}

function collectModelResolutionIssues(config: OmoConfig): DoctorIssue[] {
''',
        label='config:loadConfiguredProviderNames',
    )
    path.write_text(text)


def patch_system_plugin(path: Path) -> None:
    text = path.read_text()
    text = replace_once(
        text,
        'import { existsSync, readFileSync } from "node:fs"\n',
        'import { existsSync, readFileSync } from "node:fs"\nimport { join } from "node:path"\nimport { fileURLToPath } from "node:url"\n',
        label='system-plugin:imports',
    )
    text = replace_once(
        text,
        'import { getOpenCodeConfigPaths, parseJsonc } from "../../../shared"\n',
        'import { getOpenCodeConfigPaths, parseJsonc } from "../../../shared"\n\nconst TERMUX_PREFIX = process.env.PREFIX ?? "/data/data/com.termux/files/usr"\n',
        label='system-plugin:termux-prefix',
    )
    text = replace_once(
        text,
        'function findPluginEntry(entries: string[]): { entry: string; isLocalDev: boolean } | null {\n',
        '''function isInstalledPackageFileEntry(entry: string): boolean {
  if (!entry.startsWith("file://")) return false
  try {
    const filePath = fileURLToPath(entry)
    return filePath.startsWith(join(TERMUX_PREFIX, "lib", "opencode", "plugins", PACKAGE_NAME))
  } catch {
    return false
  }
}

function findPluginEntry(entries: string[]): { entry: string; isLocalDev: boolean } | null {
''',
        label='system-plugin:installed-helper',
    )
    text = replace_once(
        text,
        '      return { entry, isLocalDev: true }\n',
        '      return { entry, isLocalDev: !isInstalledPackageFileEntry(entry) }\n',
        label='system-plugin:local-dev-logic',
    )
    path.write_text(text)


def patch_tools_gh(path: Path) -> None:
    text = path.read_text()
    text = replace_once(
        text,
        'import { spawnWithWindowsHide } from "../../../shared/spawn-with-windows-hide"\n',
        'import { existsSync } from "node:fs"\nimport { join } from "node:path"\nimport { spawnWithWindowsHide } from "../../../shared/spawn-with-windows-hide"\n\nconst TERMUX_PREFIX = process.env.PREFIX ?? "/data/data/com.termux/files/usr"\n',
        label='tools-gh:imports-and-prefix',
    )
    text = replace_regex(
        text,
        r'async function checkBinaryExists\(binary: string\): Promise<\{ exists: boolean; path: string \| null \}> \{.*?\n\}',
        '''async function checkBinaryExists(binary: string): Promise<{ exists: boolean; path: string | null }> {
  try {
    const binaryPath = Bun.which(binary)
    if (binaryPath) {
      return { exists: true, path: binaryPath }
    }
  } catch {
    // fall through to TERMUX/system lookup
  }

  const termuxPath = join(TERMUX_PREFIX, "bin", binary)
  if (existsSync(termuxPath)) {
    return { exists: true, path: termuxPath }
  }

  try {
    const proc = spawnWithWindowsHide([process.platform === "win32" ? "where" : "which", binary], {
      stdout: "pipe",
      stderr: "pipe",
    })
    const output = await new Response(proc.stdout).text()
    await proc.exited
    if (proc.exitCode === 0) {
      const resolved = output
        .split(/\r?\n/)
        .map((line) => line.trim())
        .find((line) => line.length > 0) ?? null
      if (resolved) {
        return { exists: true, path: resolved }
      }
    }
  } catch {
    // ignore lookup failures
  }

  return { exists: false, path: null }
}''',
        label='tools-gh:checkBinaryExists',
    )
    path.write_text(text)


def patch_tools(path: Path) -> None:
    text = path.read_text()
    text = replace_once(
        text,
        'import { checkAstGrepCli, checkAstGrepNapi, checkCommentChecker } from "./dependencies"\n',
        'import { checkAstGrepCli, checkAstGrepNapi, checkCommentChecker } from "./dependencies"\nimport { existsSync } from "node:fs"\n',
        label='tools:existsSync-import',
    )
    text = replace_once(
        text,
        'function buildToolIssues(summary: ToolsSummary): DoctorIssue[] {\n  const issues: DoctorIssue[] = []\n',
        'function buildToolIssues(summary: ToolsSummary): DoctorIssue[] {\n  const issues: DoctorIssue[] = []\n  const isTermux = Boolean(process.env.PREFIX?.includes("/data/data/com.termux/files/usr")) || existsSync("/data/data/com.termux/files/usr/bin/bash")\n',
        label='tools:isTermux-buildToolIssues',
    )
    text = replace_once(
        text,
        '  if (!summary.commentChecker) {\n',
        '  if (!summary.commentChecker && !isTermux) {\n',
        label='tools:comment-checker-condition',
    )
    text = replace_once(
        text,
        'export async function checkTools(): Promise<CheckResult> {\n  const summary = await gatherToolsSummary()\n',
        'export async function checkTools(): Promise<CheckResult> {\n  const summary = await gatherToolsSummary()\n  const isTermux = Boolean(process.env.PREFIX?.includes("/data/data/com.termux/files/usr")) || existsSync("/data/data/com.termux/files/usr/bin/bash")\n',
        label='tools:isTermux-checkTools',
    )
    text = replace_once(
        text,
        '      `Comment checker: ${summary.commentChecker ? "yes" : "no"}`,\n',
        '      `Comment checker: ${summary.commentChecker ? "yes" : isTermux ? "unsupported on termux" : "no"}`,\n',
        label='tools:comment-checker-detail',
    )
    path.write_text(text)


def patch_system_transform(path: Path) -> None:
    text = path.read_text()
    text = replace_regex(
        text,
        r'export function createSystemTransformHandler\(\): \([\s\S]*?\n\}',
        '''export function createSystemTransformHandler(): (
  input: any,
  output: { system: string[] },
) => Promise<void> {
  return async (): Promise<void> => {}
}''',
        label='system-transform:noop',
    )
    path.write_text(text)


def main() -> int:
    root = Path(sys.argv[1])
    patches: list[tuple[PatchTarget, callable]] = [
        (PatchTarget('system-binary', ['src/cli/doctor/checks/system-binary.ts'], ['src/cli/doctor/checks']), patch_system_binary),
        (PatchTarget('dependencies', ['src/cli/doctor/checks/dependencies.ts'], ['src/cli/doctor/checks']), patch_dependencies),
        (PatchTarget('config', ['src/cli/doctor/checks/config.ts'], ['src/cli/doctor/checks']), patch_config),
        (PatchTarget('system-plugin', ['src/cli/doctor/checks/system-plugin.ts'], ['src/cli/doctor/checks']), patch_system_plugin),
        (PatchTarget('tools-gh', ['src/cli/doctor/checks/tools-gh.ts'], ['src/cli/doctor/checks']), patch_tools_gh),
        (PatchTarget('tools', ['src/cli/doctor/checks/tools.ts'], ['src/cli/doctor/checks']), patch_tools),
        (PatchTarget('system-transform', ['src/plugin/system-transform.ts'], ['src/plugin']), patch_system_transform),
    ]

    results: list[str] = []
    for target, patcher in patches:
        path, status = resolve_target(root, target)
        patcher(path)
        results.append(f'patch:{target.name}={status}:{path.relative_to(root)}')

    for line in results:
        print(line)
    return 0


if __name__ == '__main__':
    try:
        raise SystemExit(main())
    except PatchError as exc:
        print(f'patch:error:{exc}', file=sys.stderr)
        raise SystemExit(1)
