# STEP sections and the slab representation

Author: Carter Schonwald

`DATA` is a Part 21 section keyword, not an EXPRESS entity constructor and not
a slot tag. `DATA; ... ENDSEC;` contains instance assignments. Multiple DATA
sections and section parameters are permitted by the format. `HEADER` carries
file metadata, including the governing schema information.

```step
DATA;
#10=CARTESIAN_POINT('',(1.0,2.0,3.0));
#11=VERTEX_POINT('',#10);
ENDSEC;
```

This illustrative fragment declares two instances. `#10` on the right is a STEP
instance reference, not an arena address. Arguments are positional.

| Format / parser concept | Internal representation |
|---|---|
| Exchange-file envelope | `Exchange` grammar frame; no kind-9 arena wrapper |
| HEADER section | Header aggregate retained among roots |
| DATA section | `Section` grammar frame and `SectionInfo` parameters/count |
| `#id=record;` | Existing kind-11 assignment object, published as a root coordinate |
| Instance reference `#id` | Existing external-ID representation; distinct from slab-relative object coordinates |
| Entity/type constructor spelling | Existing named object, name in slot zero |
| Former kind-10 object | Removed implementation container for DATA's entity references; not required by STEP |

The distinguished root coordinates are offsets into our arena, **not STEP IDs**.
Removing the wrapper did not remove the DATA syntax or its section membership.
The earlier cleanup separately replaced packed scratch with strict Haskell
stacks; that replacement, not a file-format requirement, introduced heap nodes.
No file-format or writer changes are part of this handoff experiment.

Sources: [Part 21 exchange grammar, clause 5.5](https://www.steptools.com/stds/step/IS_final_p21e3.html),
[Library of Congress format description](https://www.loc.gov/preservation/digital/formats/fdd/fdd000448.shtml).
