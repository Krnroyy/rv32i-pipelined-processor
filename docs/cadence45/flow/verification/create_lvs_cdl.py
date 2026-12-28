# Converter for the recorded RV32I physical netlist format; historical counts are defaults.
# Requires authorized local CDL; generated CDL remains private.
import os
import re
from collections import Counter

out = os.environ["OUT"]
lvs = os.environ["LVS"]
lib = os.environ["LIB44"]

if not __debug__:
    raise RuntimeError("Run without Python -O: validation assertions must be enabled")

# For a new layout, provide independently reviewed DEF/report counts together.
# Keep the original baseline checks by default; never silently infer a pass.
overrides = ("LVS_EXPECTED_INSTANCES", "LVS_EXPECTED_FILLERS")
if any(key in os.environ for key in overrides) and not all(key in os.environ for key in overrides):
    raise RuntimeError("Set both LVS_EXPECTED_INSTANCES and LVS_EXPECTED_FILLERS")
expected_instances = int(os.environ.get(overrides[0], "18405"))
expected_fillers = int(os.environ.get(overrides[1], "8551"))
if not 0 <= expected_fillers < expected_instances:
    raise ValueError("Invalid reviewed instance/filler counts")
expected_functional = expected_instances - expected_fillers

def read(path):
    with open(path) as f:
        return f.read()

library = read(lib + "/cdl/gsclib045.cdl")
verilog = read(out + "/rv32i_final_physical.v")
defdata = read(out + "/rv32i_final.def")

joined = re.sub(r'\n[ \t]*\+', ' ', library)

subckts = dict(
    (name, pins.split())
    for name, pins in re.findall(
        r'^[ \t]*\.SUBCKT[ \t]+(\S+)[ \t]+([^\r\n]+)',
        joined, re.M | re.I
    )
)

def section(name):
    pattern = (
        r'^' + name +
        r'\s+(\d+)\s*;(.*?)^END ' + name
    )
    result = re.search(pattern, defdata, re.M | re.S)
    if not result:
        raise RuntimeError("Missing DEF section: " + name)
    return int(result.group(1)), result.group(2)

count, components = section("COMPONENTS")

expected = {
    name.replace("\\", ""): cell
    for name, cell in re.findall(
        r'^\s*-\s+(\S+)\s+(\S+)',
        components, re.M
    )
}

assert len(expected) == count == expected_instances

pin_count, pin_data = section("PINS")

ports = [
    name.replace("\\", "")
    for name in re.findall(
        r'^\s*-\s+(\S+)',
        pin_data, re.M
    )
]

assert len(ports) == pin_count
assert len(set(ports)) == pin_count
assert len(ports) == 377
assert "VDD" in ports and "VSS" in ports

verilog = re.sub(
    r'/\*.*?\*/', '', verilog, flags=re.S
)

verilog = re.sub(r'//[^\n]*', '', verilog)

module = re.search(
    r'\bmodule\s+rv32i_core\b(.*?)\bendmodule\b',
    verilog, re.S
)

assert module, "RV32I top module missing"

fillers = {
    "FILL1", "FILL2", "FILL4", "FILL8",
    "FILL16", "FILL32", "FILL64"
}

for cell in fillers:

    block = re.search(
        r'^[ \t]*\.SUBCKT[ \t]+' +
        re.escape(cell) +
        r'[ \t]+([^\r\n]+)\r?\n(.*?)'
        r'^[ \t]*\.ENDS\b',
        joined, re.M | re.S | re.I
    )

    assert block, "Missing filler definition: " + cell

    assert block.group(1).upper().split() == [
        "VDD", "VSS"
    ]

    electrical = [
        line for line in block.group(2).splitlines()
        if line.strip()
        and not line.lstrip().startswith("*")
    ]

    assert not electrical, \
        "Unexpected electrical content: " + cell

actual = {}
removed = Counter()
all_instances = []
functional_instances = []
nc_count = 0

normalized = Counter()

valid_def_nets = set()

for section_name in ("NETS", "SPECIALNETS"):

    _, net_data = section(section_name)

    valid_def_nets.update(
        name.replace("\\", "")
        for name in re.findall(
            r'^\s*-\s+(\S+)',
            net_data, re.M
        )
    )



for statement in module.group(1).split(";"):

    match = re.match(
        r'^\s*(\w+)\s+(\S+)\s*\((.*)\)\s*$',
        statement, re.S
    )

    if not match:
        continue

    cell, inst, connections = match.groups()

    if cell not in subckts:
        continue

    inst = inst.replace("\\", "")

    assert inst not in actual, \
        "Duplicate instance: " + inst

    pins = {
        pin.upper(): net.strip().replace("\\", "")
        for pin, net in re.findall(
            r'\.(\w+)\s*\(\s*([^()]*)\s*\)',
            connections, re.S
        )
    }

    ordered = []

    for pin in subckts[cell]:

        key = pin.upper()

        if key not in pins:
            raise RuntimeError(
                "Missing pin %s on %s (%s)" %
                (pin, inst, cell)
            )


        raw_net = pins[key]

        net = re.sub(r'\s+(?=\[\d+\])', '', raw_net)

        if re.search(r'\s', net):

            raise RuntimeError(
                "Unsupported whitespace in net: " + raw_net
            )

        if net != raw_net:

            assert net in valid_def_nets, \
                "Normalized net not found in DEF: " + net

            normalized[raw_net] += 1

        if not net:
            nc_count += 1
            net = "__NC_%d" % nc_count

        if any(ch in net for ch in "'{}"):
            raise RuntimeError(
                "Unsupported expression: " + net
            )

        ordered.append(net)

    line = "X%s %s %s\n" % (
        inst, " ".join(ordered), cell
    )

    actual[inst] = cell
    all_instances.append(line)

    if cell in fillers:

        assert ordered == ["VDD", "VSS"]
        removed[cell] += 1

    else:
        functional_instances.append(line)

if expected != actual:

    missing = set(expected) - set(actual)
    extra = set(actual) - set(expected)

    print("Missing instances:", sorted(missing)[:20])
    print("Extra instances:", sorted(extra)[:20])

    raise RuntimeError("DEF and CDL instance mismatch")

assert sum(removed.values()) == expected_fillers
assert len(functional_instances) == expected_functional

def write_cdl(path, instances):

    with open(path, "w") as f:

        f.write("* RV32I final ECO LVS reference\n")
        f.write(".SUBCKT rv32i_core ")

        for i in range(0, len(ports), 12):

            if i > 0:
                f.write("+ ")

            f.write(" ".join(ports[i:i+12]) + "\n")

        f.writelines(instances)

        f.write(".ENDS rv32i_core\n\n")
        f.write(library)

write_cdl(
    lvs + "/rv32i_source_physical.cdl",
    all_instances
)

write_cdl(
    lvs + "/rv32i_source_functional.cdl",
    functional_instances
)

print("Top module: rv32i_core")
print("Top-level pins:", len(ports))
print("Expected physical instances:", len(expected))
print("Converted physical instances:", len(actual))
print("Verified empty filler instances:", sum(removed.values()))
print("Functional instances:", len(functional_instances))
print("Explicit unconnected pins:", nc_count)
print("Filler breakdown:", dict(removed))
print("===== RV32I LVS SOURCE PREPARATION PASSED =====")


print("Normalized bus references:", sum(normalized.values()))
print("Unique normalized bus names:", len(normalized))

for name, count in sorted(normalized.items())[:10]:
    print(repr(name), ":", count)
