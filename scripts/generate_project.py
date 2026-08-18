#!/usr/bin/env python3
"""Deterministically generate QuitSmokingApp.xcodeproj/project.pbxproj.

Run from the project root:
    python3 scripts/generate_project.py

Object IDs are hashes of (kind, path), so re-running after adding or removing
source files keeps existing IDs stable.
"""

import hashlib
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
PROJECT_NAME = "QuitSmokingApp"
SOURCE_DIR = ROOT / PROJECT_NAME
PRODUCT_REF_NAME = f"{PROJECT_NAME}.app"
TARGET_NAME = PROJECT_NAME
BUNDLE_ID = "com.quitsmoking.tracker"
DEPLOYMENT_TARGET = "16.0"
DEVELOPMENT_REGION = "zh-Hans"
KNOWN_REGIONS = ("zh-Hans", "en", "Base")

T = "\t"


def oid(kind: str, name: str) -> str:
    return hashlib.md5(f"{kind}:{name}".encode("utf-8")).hexdigest()[:24].upper()


def q(value: str) -> str:
    return f'"{value}"'


# ---------------------------------------------------------------------------
# Collect sources
# ---------------------------------------------------------------------------

swift_files = sorted(p for p in SOURCE_DIR.rglob("*.swift") if p.is_file())
asset_catalogs = sorted(p for p in SOURCE_DIR.rglob("*.xcassets") if p.is_dir())

if not swift_files:
    raise SystemExit(f"no Swift files found under {SOURCE_DIR}")


def rel(path: pathlib.Path) -> str:
    return str(path.relative_to(SOURCE_DIR))


# Nested dict tree mirroring the on-disk layout; files are {"__file__": True}.
tree: dict = {}


def insert(node: dict, parts: list, is_file: bool) -> None:
    head = parts[0]
    if len(parts) == 1:
        node[head] = {"__file__": True} if is_file else {}
        return
    child = node.setdefault(head, {})
    insert(child, parts[1:], is_file)


for f in swift_files:
    insert(tree, rel(f).split("/"), True)
for a in asset_catalogs:
    insert(tree, rel(a).split("/"), True)

# ---------------------------------------------------------------------------
# IDs
# ---------------------------------------------------------------------------

file_ref_ids = {rel(f): oid("fr", rel(f)) for f in swift_files}
file_ref_ids.update({rel(a): oid("fr", rel(a)) for a in asset_catalogs})
build_file_ids = {rel(f): oid("bf", rel(f)) for f in swift_files}
build_file_ids.update({rel(a): oid("bf", rel(a)) for a in asset_catalogs})

group_ids: dict = {}


def collect_groups(node: dict, prefix: str) -> None:
    for name, child in node.items():
        if name == "__file__":
            continue
        path = f"{prefix}/{name}" if prefix else name
        group_ids[path] = oid("grp", path)
        collect_groups(child, path)


collect_groups(tree, "")

root_source_group_id = oid("grp", "source-root")
main_group_id = oid("grp", "main")
products_group_id = oid("grp", "products")

sources_phase_id = oid("ph", "Sources")
frameworks_phase_id = oid("ph", "Frameworks")
resources_phase_id = oid("ph", "Resources")

target_id = oid("tgt", TARGET_NAME)
product_ref_id = oid("prod", PRODUCT_REF_NAME)
project_id = oid("prj", "project")
project_config_list_id = oid("lst", "project")
target_config_list_id = oid("lst", "target")
project_debug_id = oid("cfg", "project-Debug")
project_release_id = oid("cfg", "project-Release")
target_debug_id = oid("cfg", "target-Debug")
target_release_id = oid("cfg", "target-Release")

# ---------------------------------------------------------------------------
# Emit
# ---------------------------------------------------------------------------

out: list = []


def w(line: str = "") -> None:
    out.append(line)


w("// !$*UTF8*$!")
w("{")
w(T + "archiveVersion = 1;")
w(T + "classes = {")
w(T + "};")
w(T + "objectVersion = 56;")
w(T + "objects = {")
w()

# PBXBuildFile
w("/* Begin PBXBuildFile section */")
for f in swift_files:
    p = rel(f)
    w(f"{T}{build_file_ids[p]} /* {p} in Sources */ = {{isa = PBXBuildFile; fileRef = {file_ref_ids[p]} /* {p} */; }};")
for a in asset_catalogs:
    p = rel(a)
    w(f"{T}{build_file_ids[p]} /* {p} in Resources */ = {{isa = PBXBuildFile; fileRef = {file_ref_ids[p]} /* {p} */; }};")
w("/* End PBXBuildFile section */")
w()

# PBXFileReference
w("/* Begin PBXFileReference section */")
for f in swift_files:
    p = rel(f)
    w(f"{T}{file_ref_ids[p]} /* {f.name} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {q(f.name)}; sourceTree = \"<group>\"; }};")
for a in asset_catalogs:
    p = rel(a)
    w(f"{T}{file_ref_ids[p]} /* {a.name} */ = {{isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = {q(a.name)}; sourceTree = \"<group>\"; }};")
w(f"{T}{product_ref_id} /* {PRODUCT_REF_NAME} */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = {q(PRODUCT_REF_NAME)}; sourceTree = BUILT_PRODUCTS_DIR; }};")
w("/* End PBXFileReference section */")
w()

# PBXFrameworksBuildPhase
w("/* Begin PBXFrameworksBuildPhase section */")
w(f"{T}{frameworks_phase_id} /* Frameworks */ = {{")
w(f"{T}{T}isa = PBXFrameworksBuildPhase;")
w(f"{T}{T}buildActionMask = 2147483647;")
w(f"{T}{T}files = (")
w(f"{T}{T});")
w(f"{T}{T}runOnlyForDeploymentPostprocessing = 0;")
w(f"{T}}};")
w("/* End PBXFrameworksBuildPhase section */")
w()

# PBXGroup
w("/* Begin PBXGroup section */")


def emit_groups(node: dict, prefix: str) -> None:
    for name in sorted(node):
        child = node[name]
        if child == {"__file__": True}:
            continue
        path = f"{prefix}/{name}" if prefix else name
        w(f"{T}{group_ids[path]} /* {name} */ = {{")
        w(f"{T}{T}isa = PBXGroup;")
        w(f"{T}{T}children = (")
        for child_name in sorted(child):
            child_path = f"{path}/{child_name}"
            if child[child_name] == {"__file__": True}:
                w(f"{T}{T}{T}{file_ref_ids[child_path]} /* {child_name} */,")
            else:
                w(f"{T}{T}{T}{group_ids[child_path]} /* {child_name} */,")
        w(f"{T}{T});")
        w(f"{T}{T}path = {q(name)};")
        w(f"{T}{T}sourceTree = \"<group>\";")
        w(f"{T}}};")
        emit_groups(child, path)


emit_groups(tree, "")

w(f"{T}{root_source_group_id} /* {PROJECT_NAME} */ = {{")
w(f"{T}{T}isa = PBXGroup;")
w(f"{T}{T}children = (")
for name in sorted(tree):
    if tree[name] == {"__file__": True}:
        w(f"{T}{T}{T}{file_ref_ids[name]} /* {name} */,")
    else:
        w(f"{T}{T}{T}{group_ids[name]} /* {name} */,")
w(f"{T}{T});")
w(f"{T}{T}path = {q(PROJECT_NAME)};")
w(f"{T}{T}sourceTree = \"<group>\";")
w(f"{T}}};")

w(f"{T}{main_group_id} = {{")
w(f"{T}{T}isa = PBXGroup;")
w(f"{T}{T}children = (")
w(f"{T}{T}{T}{root_source_group_id} /* {PROJECT_NAME} */,")
w(f"{T}{T}{T}{products_group_id} /* Products */,")
w(f"{T}{T});")
w(f"{T}{T}sourceTree = \"<group>\";")
w(f"{T}}};")

w(f"{T}{products_group_id} /* Products */ = {{")
w(f"{T}{T}isa = PBXGroup;")
w(f"{T}{T}children = (")
w(f"{T}{T}{T}{product_ref_id} /* {PRODUCT_REF_NAME} */,")
w(f"{T}{T});")
w(f"{T}{T}name = Products;")
w(f"{T}{T}sourceTree = \"<group>\";")
w(f"{T}}};")
w("/* End PBXGroup section */")
w()

# PBXNativeTarget
w("/* Begin PBXNativeTarget section */")
w(f"{T}{target_id} /* {TARGET_NAME} */ = {{")
w(f"{T}{T}isa = PBXNativeTarget;")
w(f"{T}{T}buildConfigurationList = {target_config_list_id} /* Build configuration list for PBXNativeTarget \"{TARGET_NAME}\" */;")
w(f"{T}{T}buildPhases = (")
w(f"{T}{T}{T}{sources_phase_id} /* Sources */,")
w(f"{T}{T}{T}{frameworks_phase_id} /* Frameworks */,")
w(f"{T}{T}{T}{resources_phase_id} /* Resources */,")
w(f"{T}{T});")
w(f"{T}{T}buildRules = (")
w(f"{T}{T});")
w(f"{T}{T}dependencies = (")
w(f"{T}{T});")
w(f"{T}{T}name = {TARGET_NAME};")
w(f"{T}{T}productName = {TARGET_NAME};")
w(f"{T}{T}productReference = {product_ref_id} /* {PRODUCT_REF_NAME} */;")
w(f"{T}{T}productType = \"com.apple.product-type.application\";")
w(f"{T}}};")
w("/* End PBXNativeTarget section */")
w()

# PBXProject
w("/* Begin PBXProject section */")
w(f"{T}{project_id} /* Project object */ = {{")
w(f"{T}{T}isa = PBXProject;")
w(f"{T}{T}attributes = {{")
w(f"{T}{T}{T}BuildIndependentTargetsInParallel = 1;")
w(f"{T}{T}{T}LastSwiftUpdateCheck = 1600;")
w(f"{T}{T}{T}LastUpgradeCheck = 1600;")
w(f"{T}{T}{T}TargetAttributes = {{")
w(f"{T}{T}{T}{T}{target_id} = {{")
w(f"{T}{T}{T}{T}{T}CreatedOnToolsVersion = 16.0;")
w(f"{T}{T}{T}{T}}};")
w(f"{T}{T}{T}}};")
w(f"{T}{T}}};")
w(f"{T}{T}buildConfigurationList = {project_config_list_id} /* Build configuration list for PBXProject \"{PROJECT_NAME}\" */;")
w(f"{T}{T}compatibilityVersion = \"Xcode 14.0\";")
w(f"{T}{T}developmentRegion = {q(DEVELOPMENT_REGION)};")
w(f"{T}{T}hasScannedForEncodings = 0;")
w(f"{T}{T}knownRegions = (")
for region in KNOWN_REGIONS:
    w(f"{T}{T}{T}{q(region)},")
w(f"{T}{T});")
w(f"{T}{T}mainGroup = {main_group_id};")
w(f"{T}{T}productRefGroup = {products_group_id} /* Products */;")
w(f"{T}{T}projectDirPath = \"\";")
w(f"{T}{T}projectRoot = \"\";")
w(f"{T}{T}targets = (")
w(f"{T}{T}{T}{target_id} /* {TARGET_NAME} */,")
w(f"{T}{T});")
w(f"{T}}};")
w("/* End PBXProject section */")
w()

# PBXResourcesBuildPhase
w("/* Begin PBXResourcesBuildPhase section */")
w(f"{T}{resources_phase_id} /* Resources */ = {{")
w(f"{T}{T}isa = PBXResourcesBuildPhase;")
w(f"{T}{T}buildActionMask = 2147483647;")
w(f"{T}{T}files = (")
for a in asset_catalogs:
    p = rel(a)
    w(f"{T}{T}{T}{build_file_ids[p]} /* {p} in Resources */,")
w(f"{T}{T});")
w(f"{T}{T}runOnlyForDeploymentPostprocessing = 0;")
w(f"{T}}};")
w("/* End PBXResourcesBuildPhase section */")
w()

# PBXSourcesBuildPhase
w("/* Begin PBXSourcesBuildPhase section */")
w(f"{T}{sources_phase_id} /* Sources */ = {{")
w(f"{T}{T}isa = PBXSourcesBuildPhase;")
w(f"{T}{T}buildActionMask = 2147483647;")
w(f"{T}{T}files = (")
for f in swift_files:
    p = rel(f)
    w(f"{T}{T}{T}{build_file_ids[p]} /* {p} in Sources */,")
w(f"{T}{T});")
w(f"{T}{T}runOnlyForDeploymentPostprocessing = 0;")
w(f"{T}}};")
w("/* End PBXSourcesBuildPhase section */")
w()

# XCBuildConfiguration
w("/* Begin XCBuildConfiguration section */")

CLANG_WARNINGS = [
    "CLANG_ANALYZER_NONNULL = YES;",
    "CLANG_ANALYZER_NUMBER_OBJECT_CONVERSION = YES_AGGRESSIVE;",
    "CLANG_CXX_LANGUAGE_STANDARD = \"gnu++20\";",
    "CLANG_ENABLE_MODULES = YES;",
    "CLANG_ENABLE_OBJC_ARC = YES;",
    "CLANG_ENABLE_OBJC_WEAK = YES;",
    "CLANG_WARN_BLOCK_CAPTURE_AUTORELEASING = YES;",
    "CLANG_WARN_BOOL_CONVERSION = YES;",
    "CLANG_WARN_COMMA = YES;",
    "CLANG_WARN_CONSTANT_CONVERSION = YES;",
    "CLANG_WARN_DEPRECATED_OBJC_IMPLEMENTATIONS = YES;",
    "CLANG_WARN_DIRECT_OBJC_ISA_USAGE = YES_ERROR;",
    "CLANG_WARN_DOCUMENTATION_COMMENTS = YES;",
    "CLANG_WARN_EMPTY_BODY = YES;",
    "CLANG_WARN_ENUM_CONVERSION = YES;",
    "CLANG_WARN_INFINITE_RECURSION = YES;",
    "CLANG_WARN_INT_CONVERSION = YES;",
    "CLANG_WARN_NON_LITERAL_NULL_CONVERSION = YES;",
    "CLANG_WARN_OBJC_IMPLICIT_RETAIN_SELF = YES;",
    "CLANG_WARN_OBJC_LITERAL_CONVERSION = YES;",
    "CLANG_WARN_OBJC_ROOT_CLASS = YES_ERROR;",
    "CLANG_WARN_QUOTED_INCLUDE_IN_FRAMEWORK_HEADER = YES;",
    "CLANG_WARN_RANGE_LOOP_ANALYSIS = YES;",
    "CLANG_WARN_STRICT_PROTOTYPES = YES;",
    "CLANG_WARN_SUSPICIOUS_MOVE = YES;",
    "CLANG_WARN_UNGUARDED_AVAILABILITY = YES_AGGRESSIVE;",
    "CLANG_WARN_UNREACHABLE_CODE = YES;",
    "CLANG_WARN__DUPLICATE_METHOD_MATCH = YES;",
]

COMMON_PROJECT = [
    "ALWAYS_SEARCH_USER_PATHS = NO;",
    "ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = YES;",
    "ENABLE_STRICT_OBJC_MSGSEND = YES;",
    "ENABLE_USER_SCRIPT_SANDBOXING = YES;",
    "GCC_C_LANGUAGE_STANDARD = gnu17;",
    "GCC_NO_COMMON_BLOCKS = YES;",
    "GCC_WARN_64_TO_32_BIT_CONVERSION = YES;",
    "GCC_WARN_ABOUT_RETURN_TYPE = YES_ERROR;",
    "GCC_WARN_UNDECLARED_SELECTOR = YES;",
    "GCC_WARN_UNINITIALIZED_AUTOS = YES_AGGRESSIVE;",
    "GCC_WARN_UNUSED_FUNCTION = YES;",
    "GCC_WARN_UNUSED_VARIABLE = YES;",
    f"IPHONEOS_DEPLOYMENT_TARGET = {DEPLOYMENT_TARGET};",
    "LOCALIZATION_PREFERS_STRING_CATALOGS = YES;",
    "MTL_FAST_MATH = YES;",
    "SDKROOT = iphoneos;",
    "SUPPORTED_PLATFORMS = \"iphoneos iphonesimulator\";",
]

PROJECT_DEBUG = COMMON_PROJECT + CLANG_WARNINGS + [
    "COPY_PHASE_STRIP = NO;",
    "DEBUG_INFORMATION_FORMAT = dwarf;",
    "ENABLE_TESTABILITY = YES;",
    "GCC_DYNAMIC_NO_PIC = NO;",
    "GCC_OPTIMIZATION_LEVEL = 0;",
    "GCC_PREPROCESSOR_DEFINITIONS = (",
    T + "\"DEBUG=1\",",
    T + "\"$(inherited)\",",
    ");",
    "MTL_ENABLE_DEBUG_INFO = INCLUDE_SOURCE;",
    "ONLY_ACTIVE_ARCH = YES;",
    "SWIFT_ACTIVE_COMPILATION_CONDITIONS = \"DEBUG $(inherited)\";",
    "SWIFT_OPTIMIZATION_LEVEL = \"-Onone\";",
]

PROJECT_RELEASE = COMMON_PROJECT + CLANG_WARNINGS + [
    "COPY_PHASE_STRIP = NO;",
    "DEBUG_INFORMATION_FORMAT = \"dwarf-with-dsym\";",
    "ENABLE_NS_ASSERTIONS = NO;",
    "MTL_ENABLE_DEBUG_INFO = NO;",
    "SWIFT_COMPILATION_MODE = wholemodule;",
    "SWIFT_OPTIMIZATION_LEVEL = \"-O\";",
    "VALIDATE_PRODUCT = YES;",
]

TARGET_SETTINGS = [
    "ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;",
    "ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;",
    "CODE_SIGN_STYLE = Automatic;",
    "CURRENT_PROJECT_VERSION = 1;",
    "ENABLE_PREVIEWS = YES;",
    "GENERATE_INFOPLIST_FILE = YES;",
    "INFOPLIST_KEY_CFBundleDisplayName = \"戒烟记录\";",
    "INFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES;",
    "INFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents = YES;",
    "INFOPLIST_KEY_UILaunchScreen_Generation = YES;",
    "INFOPLIST_KEY_UISupportedInterfaceOrientations = UIInterfaceOrientationPortrait;",
    f"IPHONEOS_DEPLOYMENT_TARGET = {DEPLOYMENT_TARGET};",
    "LD_RUNPATH_SEARCH_PATHS = (",
    T + "\"$(inherited)\",",
    T + "\"@executable_path/Frameworks\",",
    ");",
    "MARKETING_VERSION = 1.0;",
    f"PRODUCT_BUNDLE_IDENTIFIER = {BUNDLE_ID};",
    "PRODUCT_NAME = \"$(TARGET_NAME)\";",
    "SWIFT_EMIT_LOC_STRINGS = YES;",
    "SWIFT_VERSION = 5.0;",
    "TARGETED_DEVICE_FAMILY = 1;",
]


def emit_config(config_id: str, name: str, settings: list) -> None:
    w(f"{T}{config_id} /* {name} */ = {{")
    w(f"{T}{T}isa = XCBuildConfiguration;")
    w(f"{T}{T}buildSettings = {{")
    for setting in settings:
        w(f"{T}{T}{T}{setting}")
    w(f"{T}{T}}};")
    w(f"{T}{T}name = {name};")
    w(f"{T}}};")


emit_config(project_debug_id, "Debug", PROJECT_DEBUG)
emit_config(project_release_id, "Release", PROJECT_RELEASE)
emit_config(target_debug_id, "Debug", TARGET_SETTINGS)
emit_config(target_release_id, "Release", TARGET_SETTINGS)
w("/* End XCBuildConfiguration section */")
w()

# XCConfigurationList
w("/* Begin XCConfigurationList section */")
w(f"{T}{project_config_list_id} /* Build configuration list for PBXProject \"{PROJECT_NAME}\" */ = {{")
w(f"{T}{T}isa = XCConfigurationList;")
w(f"{T}{T}buildConfigurations = (")
w(f"{T}{T}{T}{project_debug_id} /* Debug */,")
w(f"{T}{T}{T}{project_release_id} /* Release */,")
w(f"{T}{T});")
w(f"{T}{T}defaultConfigurationIsVisible = 0;")
w(f"{T}{T}defaultConfigurationName = Release;")
w(f"{T}}};")

w(f"{T}{target_config_list_id} /* Build configuration list for PBXNativeTarget \"{TARGET_NAME}\" */ = {{")
w(f"{T}{T}isa = XCConfigurationList;")
w(f"{T}{T}buildConfigurations = (")
w(f"{T}{T}{T}{target_debug_id} /* Debug */,")
w(f"{T}{T}{T}{target_release_id} /* Release */,")
w(f"{T}{T});")
w(f"{T}{T}defaultConfigurationIsVisible = 0;")
w(f"{T}{T}defaultConfigurationName = Release;")
w(f"{T}}};")
w("/* End XCConfigurationList section */")

w("};")
w(f"rootObject = {project_id} /* Project object */;")
w("}")

output = ROOT / f"{PROJECT_NAME}.xcodeproj" / "project.pbxproj"
output.parent.mkdir(parents=True, exist_ok=True)
output.write_text("\n".join(out) + "\n", encoding="utf-8")
print(f"wrote {output} ({len(swift_files)} Swift files, {len(asset_catalogs)} asset catalogs)")
