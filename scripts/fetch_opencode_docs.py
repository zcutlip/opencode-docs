#!/usr/bin/env python3
"""
OpenCode documentation fetcher.
"""

import hashlib
import json
import logging
import os
import random
import re
import sys
import time
import xml.etree.ElementTree as ET
from datetime import datetime
from pathlib import Path
from urllib.parse import urlparse

import requests

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s - %(levelname)s - %(message)s",
    datefmt="%Y-%m-%d %H:%M:%S",
)
logger = logging.getLogger(__name__)

# Sitemap URLs to try (in order of preference)
SITEMAP_URLS = [
    "https://opencode.ai/sitemap.xml",
]
MANIFEST_FILE = "docs_manifest.json"

# Base URL will be discovered from sitemap
# No longer using global variable

# Headers to bypass caching and identify the script
HEADERS = {
    "User-Agent": "OpenCode-Docs-Fetcher/1.0",
    "Cache-Control": "no-cache, no-store, must-revalidate",
    "Pragma": "no-cache",
    "Expires": "0",
}

# Retry configuration
MAX_RETRIES = 3
RETRY_DELAY = 2  # initial delay in seconds
MAX_RETRY_DELAY = 30  # maximum delay in seconds
RATE_LIMIT_DELAY = 0.5  # seconds between requests


def load_manifest(docs_dir: Path) -> dict:
    """Load the manifest of previously fetched files."""
    manifest_path = docs_dir / MANIFEST_FILE
    if manifest_path.exists():
        try:
            manifest = json.loads(manifest_path.read_text())
            # Ensure required keys exist
            if "files" not in manifest:
                manifest["files"] = {}
            return manifest
        except Exception as e:
            logger.warning(f"Failed to load manifest: {e}")
    return {"files": {}, "last_updated": None}


def save_manifest(docs_dir: Path, manifest: dict) -> None:
    """Save the manifest of fetched files."""
    manifest_path = docs_dir / MANIFEST_FILE
    manifest["last_updated"] = datetime.now().isoformat()

    # Get GitHub repository from environment or use default
    github_repo = os.environ.get("GITHUB_REPOSITORY", "zcutlip/opencode-docs")
    github_ref = os.environ.get("GITHUB_REF_NAME", "main")

    # Validate repository name format (owner/repo)
    if not re.match(r"^[\w.-]+/[\w.-]+$", github_repo):
        logger.warning(f"Invalid repository format: {github_repo}, using default")
        github_repo = "zcutlip/opencode-docs"

    # Validate branch/ref name
    if not re.match(r"^[\w.-]+$", github_ref):
        logger.warning(f"Invalid ref format: {github_ref}, using default")
        github_ref = "main"

    manifest["base_url"] = (
        f"https://codeberg.org/{github_repo}/raw/branch/{github_ref}/docs/"
    )
    manifest["github_repository"] = github_repo
    manifest["github_ref"] = github_ref
    manifest["description"] = (
        "OpenCode documentation manifest. Keys are filenames, append to base_url for full URL."
    )
    manifest_path.write_text(json.dumps(manifest, indent=2))


def url_to_safe_filename(url_path: str) -> str:
    """Convert a URL path to a safe filename that preserves hierarchy only when needed."""
    # Remove known prefix patterns
    for prefix in ["/docs/"]:
        if prefix in url_path:
            path = url_path.split(prefix)[-1]
            break
    else:
        path = url_path

    # If no subdirectories, just use the filename
    if "/" not in path:
        return path + ".md" if not path.endswith(".md") else path

    # For subdirectories, replace slashes with double underscores
    # e.g., "advanced/setup" becomes "advanced__setup.md"
    safe_name = path.replace("/", "__")
    if not safe_name.endswith(".md"):
        safe_name += ".md"
    return safe_name


def discover_sitemap_and_base_url(session: requests.Session) -> tuple[str, str]:
    """
    Discover the sitemap URL and extract the base URL from it.

    Returns:
        Tuple of (sitemap_url, base_url)
    """
    for sitemap_url in SITEMAP_URLS:
        try:
            logger.info(f"Trying sitemap: {sitemap_url}")
            response = session.get(sitemap_url, headers=HEADERS, timeout=30)
            if response.status_code == 200:
                # Extract base URL from the first URL in sitemap
                # Parse XML safely to prevent XXE attacks
                try:
                    # Try with security parameters (Python 3.8+)
                    parser = ET.XMLParser(
                        forbid_dtd=True, forbid_entities=True, forbid_external=True
                    )
                    root = ET.fromstring(response.content, parser=parser)
                except TypeError:
                    # Fallback for older Python versions
                    logger.warning(
                        "XMLParser security parameters not available, using default parser"
                    )
                    root = ET.fromstring(response.content)

                # Try with namespace first
                namespace = {"ns": "http://www.sitemaps.org/schemas/sitemap/0.9"}
                first_url = None
                for url_elem in root.findall(".//ns:url", namespace):
                    loc_elem = url_elem.find("ns:loc", namespace)
                    if loc_elem is not None and loc_elem.text:
                        first_url = loc_elem.text
                        break

                # If no URLs found, try without namespace
                if not first_url:
                    for loc_elem in root.findall(".//loc"):
                        if loc_elem.text:
                            first_url = loc_elem.text
                            break

                if first_url:
                    parsed = urlparse(first_url)
                    base_url = f"{parsed.scheme}://{parsed.netloc}"
                    logger.info(f"Found sitemap at {sitemap_url}, base URL: {base_url}")
                    return sitemap_url, base_url
        except Exception as e:
            logger.warning(f"Failed to fetch {sitemap_url}: {e}")
            continue

    raise Exception("Could not find a valid sitemap")


def discover_languages(urls: list[str]) -> set[str]:
    """
    Dynamically discover language segments from sitemap URLs.

    A language segment mirrors root English structure: every page under
    /docs/<lang>/ has a corresponding root English page at /docs/<same-path>.
    Categories don't mirror — they contain new content not at root.

    Algorithm:
    1. Build all_paths = set of every path after /docs/
    2. Build segment_to_tails map (segment = first folder, tail = rest)
    3. For each segment matching language-code regex:
       - Test if all its stripped tails exist in all_paths
       - If yes and >=2 tails, it's a confirmed language
    """
    import re

    # Collect all paths after /docs/
    all_paths = set()
    segment_to_tails = {}  # dict[str, set[str]]

    for url in urls:
        parsed = urlparse(url)
        path = parsed.path

        if not path.startswith("/docs/"):
            continue
        if path == "/docs" or path == "/docs/":
            continue

        after_docs = path[len("/docs/") :]  # e.g., "config" or "uk/config"

        # Remove trailing slash and .html
        if after_docs.endswith("/"):
            after_docs = after_docs[:-1]
        if after_docs.endswith(".html"):
            after_docs = after_docs[:-5]

        if not after_docs:
            continue

        all_paths.add(after_docs)

        parts = after_docs.split("/", 1)  # split on first slash only
        if len(parts) == 2:
            segment = parts[0]
            tail = parts[1]
            if tail:  # non-empty tail
                segment_to_tails.setdefault(segment, set()).add(tail)

    # Language code regex: 2 lowercase letters, optionally with hyphen + 2-3 more
    lang_pattern = re.compile(r"^[a-z]{2}(-[a-z]{2,3})?$")

    discovered_languages = set()

    for segment, tails in segment_to_tails.items():
        # Pre-filter: must look like a language code
        if not lang_pattern.match(segment):
            continue

        # Need at least 2 tails to confirm structural mirroring
        if len(tails) < 2:
            continue

        # Structural test: every stripped tail must exist in all_paths
        # (i.e., /docs/<lang>/X exists means /docs/X must also exist)
        if all(tail in all_paths for tail in tails):
            discovered_languages.add(segment)

    return discovered_languages


def discover_opencode_pages(session: requests.Session, sitemap_url: str) -> list[str]:
    """
    Dynamically discover all OpenCode documentation pages from the sitemap.
    Filters to English docs only, excluding language-prefixed paths.
    """
    logger.info("Discovering documentation pages from sitemap...")

    try:
        response = session.get(sitemap_url, headers=HEADERS, timeout=30)
        response.raise_for_status()

        # Parse XML sitemap safely
        try:
            # Try with security parameters (Python 3.8+)
            parser = ET.XMLParser(
                forbid_dtd=True, forbid_entities=True, forbid_external=True
            )
            root = ET.fromstring(response.content, parser=parser)
        except TypeError:
            # Fallback for older Python versions
            logger.warning(
                "XMLParser security parameters not available, using default parser"
            )
            root = ET.fromstring(response.content)

        # Extract all URLs from sitemap
        urls = []

        # Try with namespace first
        namespace = {"ns": "http://www.sitemaps.org/schemas/sitemap/0.9"}
        for url_elem in root.findall(".//ns:url", namespace):
            loc_elem = url_elem.find("ns:loc", namespace)
            if loc_elem is not None and loc_elem.text:
                urls.append(loc_elem.text)

        # If no URLs found, try without namespace
        if not urls:
            for loc_elem in root.findall(".//loc"):
                if loc_elem.text:
                    urls.append(loc_elem.text)

        logger.info(f"Found {len(urls)} total URLs in sitemap")

        # Filter for ENGLISH OpenCode documentation pages only
        opencode_pages = []

        # Dynamically discover language segments to exclude
        discovered_languages = discover_languages(urls)
        if discovered_languages:
            logger.info(f"Discovered language segments: {sorted(discovered_languages)}")
        else:
            logger.info("No language segments discovered")

        for url in urls:
            parsed = urlparse(url)
            path = parsed.path

            # Must start with /docs/
            if not path.startswith("/docs/"):
                continue

            # Skip the root docs page (no slug after /docs/)
            if path == "/docs" or path == "/docs/":
                continue

            # Skip dynamically discovered language-prefixed paths
            after_docs = path[len("/docs/") :]
            first_segment = after_docs.split("/")[0] if "/" in after_docs else None
            if first_segment and first_segment in discovered_languages:
                continue

            # Remove trailing slash
            if path.endswith("/"):
                path = path[:-1]

            # Remove any file extension
            if path.endswith(".html"):
                path = path[:-5]

            opencode_pages.append(path)

        # Remove duplicates and sort
        opencode_pages = sorted(list(set(opencode_pages)))

        logger.info(f"Discovered {len(opencode_pages)} OpenCode documentation pages")

        return opencode_pages

    except Exception as e:
        logger.error(f"Failed to discover pages from sitemap: {e}")
        logger.warning("Falling back to essential pages...")

        # Fallback list of OpenCode documentation pages
        return [
            "/docs/config",
            "/docs/providers",
            "/docs/network",
            "/docs/enterprise",
            "/docs/troubleshooting",
            "/docs/windows-wsl",
            "/docs/go",
            "/docs/tui",
            "/docs/cli",
            "/docs/web",
            "/docs/ide",
            "/docs/zen",
            "/docs/share",
            "/docs/github",
            "/docs/gitlab",
            "/docs/tools",
            "/docs/rules",
            "/docs/agents",
            "/docs/models",
            "/docs/themes",
            "/docs/keybinds",
            "/docs/commands",
            "/docs/formatters",
            "/docs/permissions",
            "/docs/lsp",
            "/docs/mcp-servers",
            "/docs/acp",
            "/docs/skills",
            "/docs/custom-tools",
            "/docs/sdk",
            "/docs/server",
            "/docs/plugins",
            "/docs/ecosystem",
        ]


def validate_markdown_content(content: str, filename: str) -> None:
    """
    Validate that content is proper markdown.
    Raises ValueError if validation fails.
    """
    # Check for HTML content
    if not content or content.startswith("<!DOCTYPE") or "<html" in content[:100]:
        raise ValueError("Received HTML instead of markdown")

    # Check minimum length
    if len(content.strip()) < 50:
        raise ValueError(f"Content too short ({len(content)} bytes)")

    # Check for common markdown elements
    lines = content.split("\n")
    markdown_indicators = [
        "# ",  # Headers
        "## ",
        "### ",
        "```",  # Code blocks
        "- ",  # Lists
        "* ",
        "1. ",
        "[",  # Links
        "**",  # Bold
        "_",  # Italic
        "> ",  # Quotes
    ]

    # Count markdown indicators
    indicator_count = 0
    for line in lines[:50]:  # Check first 50 lines
        for indicator in markdown_indicators:
            if line.strip().startswith(indicator) or indicator in line:
                indicator_count += 1
                break

    # Require at least some markdown formatting
    if indicator_count < 3:
        raise ValueError(
            f"Content doesn't appear to be markdown (only {indicator_count} markdown indicators found)"
        )

    # Check for common documentation patterns
    doc_patterns = [
        "installation",
        "usage",
        "example",
        "api",
        "configuration",
        "opencode",
        "code",
    ]
    content_lower = content.lower()
    pattern_found = any(pattern in content_lower for pattern in doc_patterns)

    if not pattern_found:
        logger.warning(
            f"Content for {filename} doesn't contain expected documentation patterns"
        )


def fetch_markdown_content(
    path: str, session: requests.Session, base_url: str
) -> tuple[str, str]:
    """
    Fetch markdown content with better error handling and validation.
    """
    markdown_url = f"{base_url}{path}.md"
    filename = url_to_safe_filename(path)

    logger.info(f"Fetching: {markdown_url} -> {filename}")

    for attempt in range(MAX_RETRIES):
        try:
            response = session.get(
                markdown_url, headers=HEADERS, timeout=30, allow_redirects=True
            )

            # Handle specific HTTP errors
            if response.status_code == 429:  # Rate limited
                wait_time = int(response.headers.get("Retry-After", 60))
                logger.warning(f"Rate limited. Waiting {wait_time} seconds...")
                time.sleep(wait_time)
                continue

            response.raise_for_status()

            # Get content and validate
            content = response.text
            validate_markdown_content(content, filename)

            logger.info(
                f"Successfully fetched and validated {filename} ({len(content)} bytes)"
            )
            return filename, content

        except requests.exceptions.RequestException as e:
            logger.warning(
                f"Attempt {attempt + 1}/{MAX_RETRIES} failed for {filename}: {e}"
            )
            if attempt < MAX_RETRIES - 1:
                # Exponential backoff with jitter
                delay = min(RETRY_DELAY * (2**attempt), MAX_RETRY_DELAY)
                # Add jitter to prevent thundering herd
                jittered_delay = delay * random.uniform(0.5, 1.0)
                logger.info(f"Retrying in {jittered_delay:.1f} seconds...")
                time.sleep(jittered_delay)
            else:
                raise Exception(
                    f"Failed to fetch {filename} after {MAX_RETRIES} attempts: {e}"
                )

        except ValueError as e:
            logger.error(f"Content validation failed for {filename}: {e}")
            raise


def content_has_changed(content: str, old_hash: str) -> bool:
    """Check if content has changed based on hash."""
    new_hash = hashlib.sha256(content.encode("utf-8")).hexdigest()
    return new_hash != old_hash


def save_markdown_file(docs_dir: Path, filename: str, content: str) -> str:
    """Save markdown content and return its hash."""
    file_path = docs_dir / filename

    try:
        file_path.write_text(content, encoding="utf-8")
        content_hash = hashlib.sha256(content.encode("utf-8")).hexdigest()
        logger.info(f"Saved: {filename}")
        return content_hash
    except Exception as e:
        logger.error(f"Failed to save {filename}: {e}")
        raise


def cleanup_old_files(docs_dir: Path, current_files: set[str], manifest: dict) -> None:
    """
    Remove only files that were previously fetched but no longer exist.
    Preserves manually added files.
    """
    previous_files = set(manifest.get("files", {}).keys())
    files_to_remove = previous_files - current_files

    for filename in files_to_remove:
        if filename == MANIFEST_FILE:  # Never delete the manifest
            continue

        file_path = docs_dir / filename
        if file_path.exists():
            logger.info(f"Removing obsolete file: {filename}")
            file_path.unlink()


def main():
    """Main function with improved robustness."""
    start_time = datetime.now()
    logger.info("Starting OpenCode documentation fetch...")

    # Log configuration
    github_repo = os.environ.get("GITHUB_REPOSITORY", "zcutlip/opencode-docs")
    logger.info(f"Repository: {github_repo}")

    # Create docs directory at repository root
    docs_dir = Path(__file__).parent.parent / "docs"
    docs_dir.mkdir(exist_ok=True)
    logger.info(f"Output directory: {docs_dir}")

    # Load manifest
    manifest = load_manifest(docs_dir)

    # Statistics
    successful = 0
    failed = 0
    failed_pages = []
    fetched_files = set()
    new_manifest = {"files": {}}

    # Create a session for connection pooling
    sitemap_url = None
    with requests.Session() as session:
        # Discover sitemap and base URL
        try:
            sitemap_url, base_url = discover_sitemap_and_base_url(session)
        except Exception as e:
            logger.error(f"Failed to discover sitemap: {e}")
            logger.info("Using fallback configuration...")
            base_url = "https://opencode.ai"
            sitemap_url = None

        # Discover documentation pages dynamically
        if sitemap_url:
            documentation_pages = discover_opencode_pages(session, sitemap_url)
        else:
            # Use fallback pages if sitemap discovery failed
            documentation_pages = [
                "/docs/config",
                "/docs/providers",
                "/docs/network",
                "/docs/enterprise",
                "/docs/troubleshooting",
                "/docs/windows-wsl",
                "/docs/go",
                "/docs/tui",
                "/docs/cli",
                "/docs/web",
                "/docs/ide",
                "/docs/zen",
                "/docs/share",
                "/docs/github",
                "/docs/gitlab",
                "/docs/tools",
                "/docs/rules",
                "/docs/agents",
                "/docs/models",
                "/docs/themes",
                "/docs/keybinds",
                "/docs/commands",
                "/docs/formatters",
                "/docs/permissions",
                "/docs/lsp",
                "/docs/mcp-servers",
                "/docs/acp",
                "/docs/skills",
                "/docs/custom-tools",
                "/docs/sdk",
                "/docs/server",
                "/docs/plugins",
                "/docs/ecosystem",
            ]

        if not documentation_pages:
            logger.error("No documentation pages discovered!")
            sys.exit(1)

        # Fetch each discovered page
        for i, page_path in enumerate(documentation_pages, 1):
            logger.info(f"Processing {i}/{len(documentation_pages)}: {page_path}")

            try:
                filename, content = fetch_markdown_content(page_path, session, base_url)

                # Check if content has changed
                old_hash = manifest.get("files", {}).get(filename, {}).get("hash", "")
                old_entry = manifest.get("files", {}).get(filename, {})

                if content_has_changed(content, old_hash):
                    content_hash = save_markdown_file(docs_dir, filename, content)
                    logger.info(f"Updated: {filename}")
                    # Only update timestamp when content actually changes
                    last_updated = datetime.now().isoformat()
                else:
                    content_hash = old_hash
                    logger.info(f"Unchanged: {filename}")
                    # Keep existing timestamp for unchanged files
                    last_updated = old_entry.get(
                        "last_updated", datetime.now().isoformat()
                    )

                new_manifest["files"][filename] = {
                    "original_url": f"{base_url}{page_path}",
                    "original_md_url": f"{base_url}{page_path}.md",
                    "hash": content_hash,
                    "last_updated": last_updated,
                }

                fetched_files.add(filename)
                successful += 1

                # Rate limiting
                if i < len(documentation_pages):
                    time.sleep(RATE_LIMIT_DELAY)

            except Exception as e:
                logger.error(f"Failed to process {page_path}: {e}")
                failed += 1
                failed_pages.append(page_path)

    # Clean up old files (only those we previously fetched)
    cleanup_old_files(docs_dir, fetched_files, manifest)

    # Add metadata to manifest
    new_manifest["fetch_metadata"] = {
        "last_fetch_completed": datetime.now().isoformat(),
        "fetch_duration_seconds": (datetime.now() - start_time).total_seconds(),
        "total_pages_discovered": len(documentation_pages),
        "pages_fetched_successfully": successful,
        "pages_failed": failed,
        "failed_pages": failed_pages,
        "sitemap_url": sitemap_url,
        "base_url": base_url,
        "total_files": len(fetched_files),
        "fetch_tool_version": "1.0",
    }

    # Save new manifest
    save_manifest(docs_dir, new_manifest)

    # Summary
    duration = datetime.now() - start_time
    logger.info("\n" + "=" * 50)
    logger.info(f"Fetch completed in {duration}")
    logger.info(f"Discovered pages: {len(documentation_pages)}")
    logger.info(f"Successful: {successful}/{len(documentation_pages)}")
    logger.info(f"Failed: {failed}")

    if failed_pages:
        logger.warning("\nFailed pages (will retry next run):")
        for page in failed_pages:
            logger.warning(f"  - {page}")
        # Don't exit with error - partial success is OK
        if successful == 0:
            logger.error("No pages were fetched successfully!")
            sys.exit(1)
    else:
        logger.info("\nAll pages fetched successfully!")


if __name__ == "__main__":
    main()
