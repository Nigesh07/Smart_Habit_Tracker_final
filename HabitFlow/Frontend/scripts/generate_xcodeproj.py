#!/usr/bin/env python3
"""
Deterministic generator for HabitFlow.xcodeproj/project.pbxproj and shared scheme.
Run from HabitFlow/Frontend/:
    python3 scripts/generate_xcodeproj.py
"""
import hashlib
import os
import re

def q(val: str) -> str:
    if val and re.fullmatch(r"[A-Za-z0-9_./]+", val):
        return val
    escaped = val.replace("\\", "\\\\").replace('"', '\\"')
    return f'"{escaped}"'
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PROJECT_NAME = "HabitFlow"
XCODEPROJ_DIR = ROOT / f"{PROJECT_NAME}.xcodeproj"
SCHEMES_DIR = XCODEPROJ_DIR / "xcshareddata" / "xcschemes"


def pbx_id(seed: str) -> str:
    return hashlib.sha1(seed.encode("utf-8")).hexdigest()[:24].upper()


def collect_files(base_dir: Path):
    swift_files = []
    other_resources = []
    asset_catalogs = []
    for root, dirs, files in os.walk(base_dir):
        dirs.sort()
        files.sort()
        root_path = Path(root)
        # Treat .xcassets as a single directory resource
        if root_path.suffix == ".xcassets":
            asset_catalogs.append(root_path)
            dirs[:] = []
            continue
        for f in files:
            if f in {".DS_Store", "GoogleService-Info.plist.example"}:
                continue
            p = root_path / f
            if p.suffix == ".swift":
                swift_files.append(p)
            elif p.name == "GoogleService-Info.plist":
                other_resources.append(p)
    return swift_files, asset_catalogs, other_resources


def build_group_tree(base_path: Path, rel_paths, file_ref_map):
    tree = {"__files__": [], "__dirs__": {}}
    for rel in rel_paths:
        parts = rel.parts
        cur = tree
        for part in parts[:-1]:
            cur = cur["__dirs__"].setdefault(part, {"__files__": [], "__dirs__": {}})
        cur["__files__"].append((parts[-1], file_ref_map[rel]))
    return tree


def emit_groups(name: str, path: str, node, lines, group_seed_prefix: str):
    group_id = pbx_id(f"group:{group_seed_prefix}")
    children_ids = []
    for dname in sorted(node["__dirs__"].keys()):
        child_id = emit_groups(dname, dname, node["__dirs__"][dname], lines, f"{group_seed_prefix}/{dname}")
        children_ids.append((child_id, dname))
    for fname, fid in sorted(node["__files__"], key=lambda x: x[0]):
        children_ids.append((fid, fname))

    lines.append(f"\t\t{group_id} /* {name} */ = {{")
    lines.append("\t\t\tisa = PBXGroup;")
    lines.append("\t\t\tchildren = (")
    for cid, cname in children_ids:
        lines.append(f"\t\t\t\t{cid} /* {cname} */,")
    lines.append("\t\t\t);")
    if path:
        lines.append(f"\t\t\tpath = {q(path)};")
    lines.append("\t\t\tsourceTree = \"<group>\";")
    lines.append("\t\t};")
    return group_id


def generate():
    app_dir = ROOT / "HabitFlow"
    tests_dir = ROOT / "HabitFlowTests"
    ui_tests_dir = ROOT / "HabitFlowUITests"

    app_swift, app_assets, app_extra_res = collect_files(app_dir)
    tests_swift, _, _ = collect_files(tests_dir)
    ui_swift, _, _ = collect_files(ui_tests_dir)

    file_refs = {}  # (target_tag, rel_path) -> (file_ref_id, file_type)
    build_files = []  # (build_file_id, file_ref_id, name, phase, target_tag)

    def register(items, base: Path, target_tag: str, phase: str, file_type: str):
        rels = []
        for p in items:
            rel = p.relative_to(base)
            rels.append(rel)
            fref_id = pbx_id(f"fileref:{target_tag}:{rel.as_posix()}")
            bfile_id = pbx_id(f"buildfile:{target_tag}:{rel.as_posix()}")
            file_refs[(target_tag, rel)] = (fref_id, file_type, p.name)
            build_files.append((bfile_id, fref_id, p.name, phase, target_tag))
        return rels

    app_swift_rels = register(app_swift, app_dir, "app", "sources", "sourcecode.swift")
    app_asset_rels = register(app_assets, app_dir, "app", "resources", "folder.assetcatalog")
    app_res_rels = register(app_extra_res, app_dir, "app", "resources", "text.plist.xml")
    tests_swift_rels = register(tests_swift, tests_dir, "tests", "sources", "sourcecode.swift")
    ui_swift_rels = register(ui_swift, ui_tests_dir, "uitests", "sources", "sourcecode.swift")

    # Products
    app_prod_id = pbx_id("product:HabitFlow.app")
    tests_prod_id = pbx_id("product:HabitFlowTests.xctest")
    ui_prod_id = pbx_id("product:HabitFlowUITests.xctest")

    # SPM Firebase
    pkg_ref_id = pbx_id("pkg:firebase-ios-sdk")
    spm_products = [
        ("FirebaseCore", pbx_id("spm:FirebaseCore"), pbx_id("spmbuild:FirebaseCore")),
        ("FirebaseAuth", pbx_id("spm:FirebaseAuth"), pbx_id("spmbuild:FirebaseAuth")),
        ("FirebaseFirestore", pbx_id("spm:FirebaseFirestore"), pbx_id("spmbuild:FirebaseFirestore")),
    ]

    # Targets & Build Phases
    app_target_id = pbx_id("target:HabitFlow")
    tests_target_id = pbx_id("target:HabitFlowTests")
    ui_target_id = pbx_id("target:HabitFlowUITests")
    project_id = pbx_id("project:HabitFlow")

    app_sources_phase = pbx_id("phase:app:sources")
    app_frameworks_phase = pbx_id("phase:app:frameworks")
    app_resources_phase = pbx_id("phase:app:resources")

    tests_sources_phase = pbx_id("phase:tests:sources")
    tests_frameworks_phase = pbx_id("phase:tests:frameworks")
    tests_resources_phase = pbx_id("phase:tests:resources")

    ui_sources_phase = pbx_id("phase:uitests:sources")
    ui_frameworks_phase = pbx_id("phase:uitests:frameworks")
    ui_resources_phase = pbx_id("phase:uitests:resources")

    # Dependencies
    tests_dep_id = pbx_id("dep:tests->app")
    tests_proxy_id = pbx_id("proxy:tests->app")
    ui_dep_id = pbx_id("dep:uitests->app")
    ui_proxy_id = pbx_id("proxy:uitests->app")

    lines = [
        "// !$*UTF8*$!",
        "{",
        "\tarchiveVersion = 1;",
        "\tclasses = {",
        "\t};",
        "\tobjectVersion = 56;",
        "\tobjects = {",
        "",
        "/* Begin PBXBuildFile section */",
    ]

    for bid, fid, name, phase, _ in build_files:
        lines.append(f"\t\t{bid} /* {name} in {phase.capitalize()} */ = {{isa = PBXBuildFile; fileRef = {fid} /* {name} */; }};")
    for pname, spm_id, spm_bid in spm_products:
        lines.append(f"\t\t{spm_bid} /* {pname} in Frameworks */ = {{isa = PBXBuildFile; productRef = {spm_id} /* {pname} */; }};")

    lines += [
        "/* End PBXBuildFile section */",
        "",
        "/* Begin PBXContainerItemProxy section */",
        f"\t\t{tests_proxy_id} /* PBXContainerItemProxy */ = {{",
        "\t\t\tisa = PBXContainerItemProxy;",
        f"\t\t\tcontainerPortal = {project_id} /* Project object */;",
        "\t\t\tproxyType = 1;",
        f"\t\t\tremoteGlobalIDString = {app_target_id};",
        "\t\t\tremoteInfo = HabitFlow;",
        "\t\t};",
        f"\t\t{ui_proxy_id} /* PBXContainerItemProxy */ = {{",
        "\t\t\tisa = PBXContainerItemProxy;",
        f"\t\t\tcontainerPortal = {project_id} /* Project object */;",
        "\t\t\tproxyType = 1;",
        f"\t\t\tremoteGlobalIDString = {app_target_id};",
        "\t\t\tremoteInfo = HabitFlow;",
        "\t\t};",
        "/* End PBXContainerItemProxy section */",
        "",
        "/* Begin PBXFileReference section */",
        f"\t\t{app_prod_id} /* HabitFlow.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = HabitFlow.app; sourceTree = BUILT_PRODUCTS_DIR; }};",
        f"\t\t{tests_prod_id} /* HabitFlowTests.xctest */ = {{isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = HabitFlowTests.xctest; sourceTree = BUILT_PRODUCTS_DIR; }};",
        f"\t\t{ui_prod_id} /* HabitFlowUITests.xctest */ = {{isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = HabitFlowUITests.xctest; sourceTree = BUILT_PRODUCTS_DIR; }};",
    ]

    for (_, _), (fid, ftype, fname) in sorted(file_refs.items(), key=lambda x: x[0][1].as_posix()):
        lines.append(f"\t\t{fid} /* {fname} */ = {{isa = PBXFileReference; lastKnownFileType = {ftype}; path = {q(fname)}; sourceTree = \"<group>\"; }};")

    lines += [
        "/* End PBXFileReference section */",
        "",
        "/* Begin PBXFrameworksBuildPhase section */",
        f"\t\t{app_frameworks_phase} /* Frameworks */ = {{",
        "\t\t\tisa = PBXFrameworksBuildPhase;",
        "\t\t\tbuildActionMask = 2147483647;",
        "\t\t\tfiles = (",
    ]
    for pname, _, spm_bid in spm_products:
        lines.append(f"\t\t\t\t{spm_bid} /* {pname} in Frameworks */,")
    lines += [
        "\t\t\t);",
        "\t\t\trunOnlyForDeploymentPostprocessing = 0;",
        "\t\t};",
        f"\t\t{tests_frameworks_phase} /* Frameworks */ = {{",
        "\t\t\tisa = PBXFrameworksBuildPhase;",
        "\t\t\tbuildActionMask = 2147483647;",
        "\t\t\tfiles = (",
        "\t\t\t);",
        "\t\t\trunOnlyForDeploymentPostprocessing = 0;",
        "\t\t};",
        f"\t\t{ui_frameworks_phase} /* Frameworks */ = {{",
        "\t\t\tisa = PBXFrameworksBuildPhase;",
        "\t\t\tbuildActionMask = 2147483647;",
        "\t\t\tfiles = (",
        "\t\t\t);",
        "\t\t\trunOnlyForDeploymentPostprocessing = 0;",
        "\t\t};",
        "/* End PBXFrameworksBuildPhase section */",
        "",
        "/* Begin PBXGroup section */",
    ]

    app_ref_map = {rel: file_refs[("app", rel)][0] for rel in (app_swift_rels + app_asset_rels + app_res_rels)}
    tests_ref_map = {rel: file_refs[("tests", rel)][0] for rel in tests_swift_rels}
    ui_ref_map = {rel: file_refs[("uitests", rel)][0] for rel in ui_swift_rels}

    app_tree = build_group_tree(app_dir, app_swift_rels + app_asset_rels + app_res_rels, app_ref_map)
    tests_tree = build_group_tree(tests_dir, tests_swift_rels, tests_ref_map)
    ui_tree = build_group_tree(ui_tests_dir, ui_swift_rels, ui_ref_map)

    app_group_id = emit_groups("HabitFlow", "HabitFlow", app_tree, lines, "HabitFlow")
    tests_group_id = emit_groups("HabitFlowTests", "HabitFlowTests", tests_tree, lines, "HabitFlowTests")
    ui_group_id = emit_groups("HabitFlowUITests", "HabitFlowUITests", ui_tree, lines, "HabitFlowUITests")

    products_group_id = pbx_id("group:Products")
    main_group_id = pbx_id("group:Main")

    lines += [
        f"\t\t{products_group_id} /* Products */ = {{",
        "\t\t\tisa = PBXGroup;",
        "\t\t\tchildren = (",
        f"\t\t\t\t{app_prod_id} /* HabitFlow.app */,",
        f"\t\t\t\t{tests_prod_id} /* HabitFlowTests.xctest */,",
        f"\t\t\t\t{ui_prod_id} /* HabitFlowUITests.xctest */,",
        "\t\t\t);",
        "\t\t\tname = Products;",
        "\t\t\tsourceTree = \"<group>\";",
        "\t\t};",
        f"\t\t{main_group_id} = {{",
        "\t\t\tisa = PBXGroup;",
        "\t\t\tchildren = (",
        f"\t\t\t\t{app_group_id} /* HabitFlow */,",
        f"\t\t\t\t{tests_group_id} /* HabitFlowTests */,",
        f"\t\t\t\t{ui_group_id} /* HabitFlowUITests */,",
        f"\t\t\t\t{products_group_id} /* Products */,",
        "\t\t\t);",
        "\t\t\tsourceTree = \"<group>\";",
        "\t\t};",
        "/* End PBXGroup section */",
        "",
        "/* Begin PBXNativeTarget section */",
        f"\t\t{app_target_id} /* HabitFlow */ = {{",
        "\t\t\tisa = PBXNativeTarget;",
        f"\t\t\tbuildConfigurationList = {pbx_id('cfglist:app')} /* Build configuration list for PBXNativeTarget \"HabitFlow\" */;",
        "\t\t\tbuildPhases = (",
        f"\t\t\t\t{app_sources_phase} /* Sources */,",
        f"\t\t\t\t{app_frameworks_phase} /* Frameworks */,",
        f"\t\t\t\t{app_resources_phase} /* Resources */,",
        "\t\t\t);",
        "\t\t\tbuildRules = (",
        "\t\t\t);",
        "\t\t\tdependencies = (",
        "\t\t\t);",
        "\t\t\tname = HabitFlow;",
        "\t\t\tpackageProductDependencies = (",
    ]
    for pname, spm_id, _ in spm_products:
        lines.append(f"\t\t\t\t{spm_id} /* {pname} */,")
    lines += [
        "\t\t\t);",
        "\t\t\tproductName = HabitFlow;",
        f"\t\t\tproductReference = {app_prod_id} /* HabitFlow.app */;",
        "\t\t\tproductType = \"com.apple.product-type.application\";",
        "\t\t};",
        f"\t\t{tests_target_id} /* HabitFlowTests */ = {{",
        "\t\t\tisa = PBXNativeTarget;",
        f"\t\t\tbuildConfigurationList = {pbx_id('cfglist:tests')} /* Build configuration list for PBXNativeTarget \"HabitFlowTests\" */;",
        "\t\t\tbuildPhases = (",
        f"\t\t\t\t{tests_sources_phase} /* Sources */,",
        f"\t\t\t\t{tests_frameworks_phase} /* Frameworks */,",
        f"\t\t\t\t{tests_resources_phase} /* Resources */,",
        "\t\t\t);",
        "\t\t\tbuildRules = (",
        "\t\t\t);",
        "\t\t\tdependencies = (",
        f"\t\t\t\t{tests_dep_id} /* PBXTargetDependency */,",
        "\t\t\t);",
        "\t\t\tname = HabitFlowTests;",
        "\t\t\tproductName = HabitFlowTests;",
        f"\t\t\tproductReference = {tests_prod_id} /* HabitFlowTests.xctest */;",
        "\t\t\tproductType = \"com.apple.product-type.bundle.unit-test\";",
        "\t\t};",
        f"\t\t{ui_target_id} /* HabitFlowUITests */ = {{",
        "\t\t\tisa = PBXNativeTarget;",
        f"\t\t\tbuildConfigurationList = {pbx_id('cfglist:uitests')} /* Build configuration list for PBXNativeTarget \"HabitFlowUITests\" */;",
        "\t\t\tbuildPhases = (",
        f"\t\t\t\t{ui_sources_phase} /* Sources */,",
        f"\t\t\t\t{ui_frameworks_phase} /* Frameworks */,",
        f"\t\t\t\t{ui_resources_phase} /* Resources */,",
        "\t\t\t);",
        "\t\t\tbuildRules = (",
        "\t\t\t);",
        "\t\t\tdependencies = (",
        f"\t\t\t\t{ui_dep_id} /* PBXTargetDependency */,",
        "\t\t\t);",
        "\t\t\tname = HabitFlowUITests;",
        "\t\t\tproductName = HabitFlowUITests;",
        f"\t\t\tproductReference = {ui_prod_id} /* HabitFlowUITests.xctest */;",
        "\t\t\tproductType = \"com.apple.product-type.bundle.ui-testing\";",
        "\t\t};",
        "/* End PBXNativeTarget section */",
        "",
        "/* Begin PBXProject section */",
        f"\t\t{project_id} /* Project object */ = {{",
        "\t\t\tisa = PBXProject;",
        "\t\t\tattributes = {",
        "\t\t\t\tBuildIndependentTargetsInParallel = 1;",
        "\t\t\t\tLastSwiftUpdateCheck = 1600;",
        "\t\t\t\tLastUpgradeCheck = 1600;",
        "\t\t\t\tTargetAttributes = {",
        f"\t\t\t\t\t{app_target_id} = {{",
        "\t\t\t\t\t\tCreatedOnToolsVersion = 16.0;",
        "\t\t\t\t\t};",
        f"\t\t\t\t\t{tests_target_id} = {{",
        "\t\t\t\t\t\tCreatedOnToolsVersion = 16.0;",
        f"\t\t\t\t\t\tTestTargetID = {app_target_id};",
        "\t\t\t\t\t};",
        f"\t\t\t\t\t{ui_target_id} = {{",
        "\t\t\t\t\t\tCreatedOnToolsVersion = 16.0;",
        f"\t\t\t\t\t\tTestTargetID = {app_target_id};",
        "\t\t\t\t\t};",
        "\t\t\t\t};",
        "\t\t\t};",
        f"\t\t\tbuildConfigurationList = {pbx_id('cfglist:project')} /* Build configuration list for PBXProject \"HabitFlow\" */;",
        "\t\t\tcompatibilityVersion = \"Xcode 14.0\";",
        "\t\t\tdevelopmentRegion = en;",
        "\t\t\thasScannedForEncodings = 0;",
        "\t\t\tknownRegions = (",
        "\t\t\t\ten,",
        "\t\t\t\tBase,",
        "\t\t\t);",
        f"\t\t\tmainGroup = {main_group_id};",
        "\t\t\tpackageReferences = (",
        f"\t\t\t\t{pkg_ref_id} /* XCRemoteSwiftPackageReference \"firebase-ios-sdk\" */,",
        "\t\t\t);",
        f"\t\t\tproductRefGroup = {products_group_id} /* Products */;",
        "\t\t\tprojectDirPath = \"\";",
        "\t\t\tprojectRoot = \"\";",
        "\t\t\ttargets = (",
        f"\t\t\t\t{app_target_id} /* HabitFlow */,",
        f"\t\t\t\t{tests_target_id} /* HabitFlowTests */,",
        f"\t\t\t\t{ui_target_id} /* HabitFlowUITests */,",
        "\t\t\t);",
        "\t\t};",
        "/* End PBXProject section */",
        "",
        "/* Begin PBXResourcesBuildPhase section */",
        f"\t\t{app_resources_phase} /* Resources */ = {{",
        "\t\t\tisa = PBXResourcesBuildPhase;",
        "\t\t\tbuildActionMask = 2147483647;",
        "\t\t\tfiles = (",
    ]
    for bid, _, name, phase, ttag in build_files:
        if ttag == "app" and phase == "resources":
            lines.append(f"\t\t\t\t{bid} /* {name} in Resources */,")
    lines += [
        "\t\t\t);",
        "\t\t\trunOnlyForDeploymentPostprocessing = 0;",
        "\t\t};",
        f"\t\t{tests_resources_phase} /* Resources */ = {{isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0; }};",
        f"\t\t{ui_resources_phase} /* Resources */ = {{isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0; }};",
        "/* End PBXResourcesBuildPhase section */",
        "",
        "/* Begin PBXSourcesBuildPhase section */",
    ]
    for phase_id, ttag in [(app_sources_phase, "app"), (tests_sources_phase, "tests"), (ui_sources_phase, "uitests")]:
        lines.append(f"\t\t{phase_id} /* Sources */ = {{")
        lines.append("\t\t\tisa = PBXSourcesBuildPhase;")
        lines.append("\t\t\tbuildActionMask = 2147483647;")
        lines.append("\t\t\tfiles = (")
        for bid, _, name, phase, tag in build_files:
            if tag == ttag and phase == "sources":
                lines.append(f"\t\t\t\t{bid} /* {name} in Sources */,")
        lines.append("\t\t\t);")
        lines.append("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
        lines.append("\t\t};")

    lines += [
        "/* End PBXSourcesBuildPhase section */",
        "",
        "/* Begin PBXTargetDependency section */",
        f"\t\t{tests_dep_id} /* PBXTargetDependency */ = {{",
        "\t\t\tisa = PBXTargetDependency;",
        f"\t\t\ttarget = {app_target_id} /* HabitFlow */;",
        f"\t\t\ttargetProxy = {tests_proxy_id} /* PBXContainerItemProxy */;",
        "\t\t};",
        f"\t\t{ui_dep_id} /* PBXTargetDependency */ = {{",
        "\t\t\tisa = PBXTargetDependency;",
        f"\t\t\ttarget = {app_target_id} /* HabitFlow */;",
        f"\t\t\ttargetProxy = {ui_proxy_id} /* PBXContainerItemProxy */;",
        "\t\t};",
        "/* End PBXTargetDependency section */",
        "",
        "/* Begin XCBuildConfiguration section */",
    ]

    def emit_cfg(cid, name, settings):
        lines.append(f"\t\t{cid} /* {name} */ = {{")
        lines.append("\t\t\tisa = XCBuildConfiguration;")
        lines.append("\t\t\tbuildSettings = {")
        for k in sorted(settings.keys()):
            v = settings[k]
            if isinstance(v, list):
                lines.append(f"\t\t\t\t{k} = (")
                for item in v:
                    lines.append(f"\t\t\t\t\t\"{item}\",")
                lines.append("\t\t\t\t);")
            else:
                lines.append(f"\t\t\t\t{q(k)} = {q(v)};")
        lines.append("\t\t\t};")
        lines.append(f"\t\t\tname = {name};")
        lines.append("\t\t};")

    proj_common = {
        "ALWAYS_SEARCH_USER_PATHS": "NO",
        "CLANG_ENABLE_MODULES": "YES",
        "CLANG_ENABLE_OBJC_ARC": "YES",
        "IPHONEOS_DEPLOYMENT_TARGET": "17.0",
        "SDKROOT": "iphoneos",
        "SUPPORTED_PLATFORMS": "iphoneos iphonesimulator",
        "SWIFT_VERSION": "5.0",
        "TARGETED_DEVICE_FAMILY": "1",
    }
    proj_debug = {**proj_common, "ENABLE_TESTABILITY": "YES", "GCC_OPTIMIZATION_LEVEL": "0", "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "DEBUG $(inherited)", "SWIFT_OPTIMIZATION_LEVEL": "-Onone", "ONLY_ACTIVE_ARCH": "YES"}
    proj_release = {**proj_common, "SWIFT_COMPILATION_MODE": "wholemodule"}

    app_common = {
        "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon",
        "ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME": "AccentColor",
        "CODE_SIGN_STYLE": "Automatic",
        "CURRENT_PROJECT_VERSION": "1",
        "ENABLE_PREVIEWS": "YES",
        "GENERATE_INFOPLIST_FILE": "YES",
        "INFOPLIST_KEY_CFBundleDisplayName": "HabitFlow",
        "INFOPLIST_KEY_LSApplicationCategoryType": "public.app-category.productivity",
        "INFOPLIST_KEY_NSFaceIDUsageDescription": "HabitFlow uses Face ID to protect your private habit routines and progress.",
        "INFOPLIST_KEY_UIApplicationSceneManifest_Generation": "YES",
        "INFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents": "YES",
        "INFOPLIST_KEY_UILaunchScreen_Generation": "YES",
        "INFOPLIST_KEY_UISupportedInterfaceOrientations": "UIInterfaceOrientationPortrait",
        "INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone": "UIInterfaceOrientationPortrait",
        "IPHONEOS_DEPLOYMENT_TARGET": "17.0",
        "LD_RUNPATH_SEARCH_PATHS": ["$(inherited)", "@executable_path/Frameworks"],
        "MARKETING_VERSION": "1.0",
        "PRODUCT_BUNDLE_IDENTIFIER": "com.habitflow.habittracker",
        "PRODUCT_NAME": "$(TARGET_NAME)",
        "SUPPORTED_PLATFORMS": "iphoneos iphonesimulator",
        "SWIFT_EMIT_LOC_STRINGS": "YES",
        "SWIFT_VERSION": "5.0",
        "TARGETED_DEVICE_FAMILY": "1",
    }

    tests_common = {
        "BUNDLE_LOADER": "$(TEST_HOST)",
        "CODE_SIGN_STYLE": "Automatic",
        "CURRENT_PROJECT_VERSION": "1",
        "GENERATE_INFOPLIST_FILE": "YES",
        "IPHONEOS_DEPLOYMENT_TARGET": "17.0",
        "MARKETING_VERSION": "1.0",
        "PRODUCT_BUNDLE_IDENTIFIER": "com.habitflow.habittracker.tests",
        "PRODUCT_NAME": "$(TARGET_NAME)",
        "SUPPORTED_PLATFORMS": "iphoneos iphonesimulator",
        "SWIFT_VERSION": "5.0",
        "TARGETED_DEVICE_FAMILY": "1",
        "TEST_HOST": "$(BUILT_PRODUCTS_DIR)/HabitFlow.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/HabitFlow",
    }

    uitests_common = {
        "CODE_SIGN_STYLE": "Automatic",
        "CURRENT_PROJECT_VERSION": "1",
        "GENERATE_INFOPLIST_FILE": "YES",
        "IPHONEOS_DEPLOYMENT_TARGET": "17.0",
        "MARKETING_VERSION": "1.0",
        "PRODUCT_BUNDLE_IDENTIFIER": "com.habitflow.habittracker.uitests",
        "PRODUCT_NAME": "$(TARGET_NAME)",
        "SUPPORTED_PLATFORMS": "iphoneos iphonesimulator",
        "SWIFT_VERSION": "5.0",
        "TARGETED_DEVICE_FAMILY": "1",
        "TEST_TARGET_NAME": "HabitFlow",
    }

    emit_cfg(pbx_id("cfg:proj:Debug"), "Debug", proj_debug)
    emit_cfg(pbx_id("cfg:proj:Release"), "Release", proj_release)
    emit_cfg(pbx_id("cfg:app:Debug"), "Debug", app_common)
    emit_cfg(pbx_id("cfg:app:Release"), "Release", app_common)
    emit_cfg(pbx_id("cfg:tests:Debug"), "Debug", tests_common)
    emit_cfg(pbx_id("cfg:tests:Release"), "Release", tests_common)
    emit_cfg(pbx_id("cfg:uitests:Debug"), "Debug", uitests_common)
    emit_cfg(pbx_id("cfg:uitests:Release"), "Release", uitests_common)

    lines += [
        "/* End XCBuildConfiguration section */",
        "",
        "/* Begin XCConfigurationList section */",
    ]

    for key, def_cfg in [
        ("project", "Release"),
        ("app", "Debug"),
        ("tests", "Debug"),
        ("uitests", "Debug"),
    ]:
        short = "proj" if key == "project" else key
        lines += [
            f"\t\t{pbx_id(f'cfglist:{key}')} = {{",
            "\t\t\tisa = XCConfigurationList;",
            "\t\t\tbuildConfigurations = (",
            f"\t\t\t\t{pbx_id(f'cfg:{short}:Debug')} /* Debug */,",
            f"\t\t\t\t{pbx_id(f'cfg:{short}:Release')} /* Release */,",
            "\t\t\t);",
            "\t\t\tdefaultConfigurationIsVisible = 0;",
            f"\t\t\tdefaultConfigurationName = {def_cfg};",
            "\t\t};",
        ]

    lines += [
        "/* End XCConfigurationList section */",
        "",
        "/* Begin XCRemoteSwiftPackageReference section */",
        f"\t\t{pkg_ref_id} /* XCRemoteSwiftPackageReference \"firebase-ios-sdk\" */ = {{",
        "\t\t\tisa = XCRemoteSwiftPackageReference;",
        "\t\t\trepositoryURL = \"https://github.com/firebase/firebase-ios-sdk.git\";",
        "\t\t\trequirement = {",
        "\t\t\t\tkind = upToNextMajorVersion;",
        "\t\t\t\tminimumVersion = 12.0.0;",
        "\t\t\t};",
        "\t\t};",
        "/* End XCRemoteSwiftPackageReference section */",
        "",
        "/* Begin XCSwiftPackageProductDependency section */",
    ]

    for pname, spm_id, _ in spm_products:
        lines += [
            f"\t\t{spm_id} /* {pname} */ = {{",
            "\t\t\tisa = XCSwiftPackageProductDependency;",
            f"\t\t\tpackage = {pkg_ref_id} /* XCRemoteSwiftPackageReference \"firebase-ios-sdk\" */;",
            f"\t\t\tproductName = {pname};",
            "\t\t};",
        ]

    lines += [
        "/* End XCSwiftPackageProductDependency section */",
        "\t};",
        f"\trootObject = {project_id} /* Project object */;",
        "}",
    ]

    XCODEPROJ_DIR.mkdir(parents=True, exist_ok=True)
    SCHEMES_DIR.mkdir(parents=True, exist_ok=True)
    WORKSPACE_DIR = XCODEPROJ_DIR / "project.xcworkspace"
    WORKSPACE_DIR.mkdir(parents=True, exist_ok=True)
    (XCODEPROJ_DIR / "project.pbxproj").write_text("\n".join(lines) + "\n", encoding="utf-8")

    workspace_xml = """<?xml version="1.0" encoding="UTF-8"?>
<Workspace
   version = "1.0">
   <FileRef
      location = "self:">
   </FileRef>
</Workspace>
"""
    (WORKSPACE_DIR / "contents.xcworkspacedata").write_text(workspace_xml, encoding="utf-8")

    scheme_xml = f"""<?xml version="1.0" encoding="UTF-8"?>
<Scheme
   LastUpgradeVersion = "1600"
   version = "1.7">
   <BuildAction
      parallelizeBuildables = "YES"
      buildImplicitDependencies = "YES">
      <BuildActionEntries>
         <BuildActionEntry
            buildForTesting = "YES"
            buildForRunning = "YES"
            buildForProfiling = "YES"
            buildForArchiving = "YES"
            buildForAnalyzing = "YES">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{app_target_id}"
               BuildableName = "HabitFlow.app"
               BlueprintName = "HabitFlow"
               ReferencedContainer = "container:HabitFlow.xcodeproj">
            </BuildableReference>
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <TestAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      shouldUseLaunchSchemeArgsEnv = "YES">
      <Testables>
         <TestableReference
            skipped = "NO">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{tests_target_id}"
               BuildableName = "HabitFlowTests.xctest"
               BlueprintName = "HabitFlowTests"
               ReferencedContainer = "container:HabitFlow.xcodeproj">
            </BuildableReference>
         </TestableReference>
         <TestableReference
            skipped = "NO">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{ui_target_id}"
               BuildableName = "HabitFlowUITests.xctest"
               BlueprintName = "HabitFlowUITests"
               ReferencedContainer = "container:HabitFlow.xcodeproj">
            </BuildableReference>
         </TestableReference>
      </Testables>
   </TestAction>
   <LaunchAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      launchStyle = "0"
      useCustomWorkingDirectory = "NO"
      ignoresPersistentStateOnLaunch = "NO"
      debugDocumentVersioning = "YES"
      debugServiceExtension = "internal"
      allowLocationSimulation = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{app_target_id}"
            BuildableName = "HabitFlow.app"
            BlueprintName = "HabitFlow"
            ReferencedContainer = "container:HabitFlow.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction
      buildConfiguration = "Release"
      shouldUseLaunchSchemeArgsEnv = "YES"
      savedToolIdentifier = ""
      useCustomWorkingDirectory = "NO"
      debugDocumentVersioning = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{app_target_id}"
            BuildableName = "HabitFlow.app"
            BlueprintName = "HabitFlow"
            ReferencedContainer = "container:HabitFlow.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </ProfileAction>
   <AnalyzeAction
      buildConfiguration = "Debug">
   </AnalyzeAction>
   <ArchiveAction
      buildConfiguration = "Release"
      revealArchiveInOrganizer = "YES">
   </ArchiveAction>
</Scheme>
"""
    (SCHEMES_DIR / "HabitFlow.xcscheme").write_text(scheme_xml, encoding="utf-8")
    print(f"Generated {XCODEPROJ_DIR}")


if __name__ == "__main__":
    generate()
