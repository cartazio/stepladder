# Author: Carter Schonwald
"""Propose explicit ownership from domain vocabulary and bound inheritance.
Unmatched or ambiguous declarations are errors, never anonymous catch-all buckets.
The Haskell generator separately verifies total ownership and acyclic imports.
"""
import argparse
import csv
import re
from pathlib import Path

RULES = [
    ("DataQuality", r"A3M|PMIDQ|TSDQ|ECDQ|DATA_QUALITY|DATA_EQUIVALENCE|EQUIVALENCE_|INSPECTED_|ACCURACY_ASSOCIATED|LOCATION_OF_EXTREME|DETAILED_REPORT|SUMMARY_REPORT|SUMMARY_STATS|PREFERRED_REPORT|DETAILED_EQUIVALENCE|EXTREME_INSTANCE|VALIDATION_CRITERIA|SOFTWARE_FOR_DATA_QUALITY|DIFFERENT_BOUNDING|DIFFERENT_CENTROID|DIFFERENT_VOLUME|NON_AGREED|NON_REFERENCED_COORDINATE|WRONG_ELEMENT|INCONSISTENT_ELEMENT|INAPPROPRIATE_USE_OF_LAYER|EXCESSIVE_USE_OF_LAYERS"),
    ("Mathematics.Values", r"EXTENT_ENUMERATION|ORIENTATION_BASIS_SELECT|B_SPLINE_BASIS|COMPLEX_NUMBER_REGION|ELEMENTARY_SPACE|EXTENDED_TUPLE_SPACE|FINITE_INTEGER_INTERVAL|FINITE_REAL_INTERVAL|FINITE_SPACE|FUNCTION_SPACE|GENERATED_FINITE_NUMERIC_SPACE|INTEGER_INTERVAL_|REAL_INTERVAL_|^MATHS_|^ATOM_BASED_|^BOOLEAN_VALUE$|^NON_NEGATIVE_REAL$|^NONNEGATIVE_INTEGER$|^POSITIVE_INTEGER$|^UNSIGNED_8_BIT_INTEGER$|^ONE_OR_TWO$|^ZERO_OR_ONE$|^REAL_INTERVAL$|^LOWER_UPPER$|^OPEN_CLOSED$|^ORDERING_TYPE$|^PREFERRED_ORDERING$|^STATISTICAL_VALUE_TYPE$|^VALUE_FORMAT_TYPE$|^ELEMENTARY_SPACE_ENUMERATORS$|^LINEARLY_INDEPENDENT_ENUM$|^TUPLE_SPACE$|MATHEMATICAL_DESCRIPTION"),
    ("Geometry.Constraints", r"GEOMETRIC_CONSTRAINT|GEOMETRY_CONSTRAINT|ASSEMBLY_CONSTRAINT|SPACE_CONSTRAINT|VARIATIONAL_PARAMETER|SKETCH_|SYMMETRY_TYPE|TANGENT_CONTACT_TYPE"),
    ("Geometry.Tessellation", r"TESSELLAT"),
    ("Product.Lifecycle", r"EXPERIENCE|EVIDENCE_ITEM|REQUIREMENT_|RISK_|STATE_|STATECHAR_|ASCRIBABLE_STATE|ANALYSED_ITEM|PROJECT_ITEM|RULE_SUPERSEDED"),
    ("Administration.Identification", r"UUID|EXPRESS_IDENTIFIER|AP242_ASSIGNMENT_OBJECT|^ASSIGNMENT_OBJECT|CURRENT_ELEMENT_ASSIGNMENT|PREVIOUS_ELEMENT_ASSIGNMENT|SAME_AS_ITEM|DESCRIPTION_ITEM|DESCRIPTION_TEXT|^MESSAGE$|REPACKAGE_OPTIONS|EXTENSION_OPTIONS|EXTERNALLY_LISTED_DATA"),
    ("Geometry.Splines", r"LOCALLY_REFINED_SPLINE|SPLINE_KNOT_VALUES|U_OR_V_PARAMETER"),
    ("Geometry.Blends", r"BLEND_END|BLEND_RADIUS|TRIM_CONDITION|TRIM_INTENT|BOTTOM_CONDITION_TARGET"),
    ("Geometry.PlanarRegions", r"BOUNDED_PRIMITIVE_2D|PRIMITIVE_2D_WITH_INNER|INNER_AREA_BOUNDARY"),
    ("Geometry.Associations", r"GEOMETRY_ASSOCIATION|TOPOLOGY_ASSOCIATION|GEOMETRY_TO_TOPOLOGY|TOPOLOGY_TO_GEOMETRY|GEOMETRIC_MODEL_ITEM|GEOMETRIC_MODEL_ELEMENT"),
    ("Tolerances.Filtration", r"GPS_FILTER|GPS_FILTRATION|ANGULAR_DEVIATION|CHORDAL_DEVIATION"),
    ("Materials.Composites", r"PLY_ORIENTATION"),

    ("Kinematics", r"KINEMATIC|MECHANISM|_PAIR|^PAIR_|MOTION_|ROTATIONAL_RANGE|TRANSLATIONAL_RANGE|SPATIAL_ROTATION|YPR_|RIGID_PLACEMENT|UNLIMITED_RANGE|ROTATION_ABOUT"),
    ("Presentation", r"TEXTURE_FILE_TYPE|MARKER|SIZE_SELECT|ANNOTATION|DRAUGHTING|DRAWING|CALLOUT|TERMINATOR|LEADER|GLYPH|FONT|TEXT_|CHARACTER_|SYMBOL|STYLE|STYLED|COLOUR|COLOR|RENDER|SHADING|LIGHT_SOURCE|CAMERA|VIEW_|PRESENT|VISIB|LAYERED|AREA_OR_VIEW|AREA_IN_SET|APPLIED_AREA|BOX_|PLANAR_BOX|PLANAR_EXTENT|REPEAT_FACTOR|APPEARANCE|CENTRAL_OR_PARALLEL|SURFACE_SIDE|_DIRECTION_COUNT|DIRECTION_COUNT_SELECT"),
    ("Tolerances", r"APPROXIMATION_METHOD|TOLERANCE|DATUM|LIMITS_AND_FITS|LIMIT_CONDITION|RUNOUT_ZONE|DIMENSION|ANGULAR_LOCATION|ANGULAR_SIZE|ANGLE_RELATOR|DIRECTED_ANGLE|QUALIFIER|QUALIFICATION|VALUE_RANGE"),
    ("Mathematics.Expressions", r"EXPRESSION|_FUNCTION|FUNCTION_CALL|^DEFINED_FUNCTION$|LITERAL|VARIABLE|COMPARISON_|^EXPRESSION$|^VALUE_FUNCTION$"),
    ("Manufacturing.Features", r"FEATURE|PROFILE|PATTERN|HOLE|BOSS|BEAD|POCKET|CHAMFER|FILLET|SLOT|JOGGLE|^RIB$|^TAPER$|^THREAD$|^RETENTION$|^LOCATOR$|^APEX$|^EXTENSION$"),
    ("Manufacturing.Processes", r"PROCESS_|_PROCESS$|RESOURCE_|_RESOURCE|ELEMENT_DELIVERY|INITIAL_STATE|RESULTING_PATH"),
    ("Materials", r"MATERIAL|HARDNESS|MOMENTS_OF_INERTIA|SURFACE_TEXTURE"),
    ("Administration.Classification", r"CLASS|GROUP|CATEGORY_USAGE|NAME_|_NAME_|IDENTIFICATION|IDENTIFIED|ID_ATTRIBUTE|ATTRIBUTE_|_ATTRIBUTE|LANGUAGE|OBJECT_ROLE|ROLE_ASSOCIATION|ROLE_SELECT"),
    ("Administration.Time", r"DATE|TIME|EVENT_OCCURRENCE|DAY_IN_|WEEK_IN_"),
    ("Administration.Actions", r"ACTION|CHANGE|START_|WORK_ITEM"),
    ("Administration.Approvals", r"APPROV|CERTIF|SECURITY"),
    ("Administration.Documents", r"DOCUMENT|CONTRACT"),
    ("Administration.People", r"PERSON|ORGANIZATION"),
    ("Product.Configuration", r"CONFIGUR|EFFECTIVITY|INTERPOLATION"),
    ("Product.Definition", r"PRODUCT|USAGE_OPTION|ASSEMBLY_USAGE|MATED_PART|BREAKDOWN_ELEMENT|DISALLOWED_ASSEMBLY"),
    ("Measures", r"MEASURE|UNIT|UNCERTAINTY|LENGTH_TO_HEIGHT_RATIO|RANGE_CHARACTERISTIC"),
    ("Geometry.Solids", r"SOLID|CSG_|BREP|BOOLEAN_OPER|BOOLEAN_RESULT|^BLOCK$|BOXED_HALF_SPACE|^SPHERE$|^TORUS$|RIGHT_ANGULAR|RIGHT_CIRCULAR"),
    ("Geometry.Curves", r"CURVE|PCURVE|^TANGENT$|PERPENDICULAR_TO|PARALLEL_OFFSET"),
    ("Geometry.Surfaces", r"SURFACE"),
    ("Topology", r"EDGE|FACE|SHELL|VERTEX|PATH"),
    ("Geometry.Coordinates", r"LOCATION|POINT|PLACEMENT|TRANSFORMATION|DIRECTION|GEOMETRIC_ALIGNMENT|GEOMETRIC_INTERSECTION|CENTRE_OF_SYMMETRY"),
    ("Representation", r"CHARACTERIZED_ITEM|REPRESENTATION|SHAPE|PROPERTY|DEFAULT_MODEL_GEOMETRIC_VIEW|^ENVELOPE$|TARGET_ANNOTATED_3D_MODEL|IR_USAGE_ITEM|REPRESENTED_DEFINITION|COMPOUND_ITEM_DEFINITION|QUALITATIVE_UNCERTAINTY|DATA_ENVIRONMENT|^ENVIRONMENT$|GEOMETRIC_ITEM_SPECIFIC_USAGE"),
    ("Foundation", r"RELATIONSHIP_WITH_CONDITION|RELATIONSHIP_CONDITION|CC_SPECIFIED_ITEM|INPUT_SELECTOR|IDRM_MARKED_ITEM|EXTERNALLY_DEFINED_CURRENCY|APPLICATION_CONTEXT|CHARACTERIZED_OBJECT|EXTERNALLY_DEFINED_ITEM|EXTERNAL_SOURCE|SOURCE_ITEM|KNOWN_SOURCE|PRE_DEFINED_ITEM"),
]

def plan(rows, base):
    owners = {r["name"]: base[r["name"]].rsplit(".", 1)[0]
              for r in rows if r["name"] in base}
    for r in rows:
        if r["name"] not in owners:
            for category, pattern in RULES:
                if re.search(pattern, r["name"]):
                    owners[r["name"]] = category
                    break
    while True:
        additions = {}
        for r in rows:
            parents = r["supertypes"].split(",") if r["supertypes"] else []
            if r["name"] not in owners and parents and all(p in owners for p in parents):
                categories = {owners[p] for p in parents}
                if len(categories) == 1:
                    additions[r["name"]] = next(iter(categories))
        if not additions:
            break
        owners.update(additions)
    missing = [r["name"] for r in rows if r["name"] not in owners]
    if missing:
        raise ValueError("Unassigned: " + " ".join(missing))
    return {r["name"]: owners[r["name"]] + (".Entities" if r["kind"] == "entity" else ".Values") for r in rows}

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("inventory", type=Path)
    parser.add_argument("base", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    rows = list(csv.DictReader(args.inventory.open(encoding="utf-8-sig"), delimiter="\t"))
    base = dict(line.split() for line in args.base.read_text().splitlines() if line and not line.startswith("#"))
    owners = plan(rows, base)
    with args.output.open("x", encoding="utf-8") as out:
        out.write("# Author: Carter Schonwald\n# Explicit semantic ownership; validate against bound stored-value edges.\n")
        out.writelines(name + " " + owners[name] + "\n" for name in sorted(owners))
    print(len(owners), "declarations;", len(set(owners.values())), "owners")
