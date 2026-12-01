###########################
# 'Hello, world!' Snakemake example - containerized, with the hostnames of the nodes involved
#
# Forked from https://github.com/jperkel/Snakemake_example
#
# Changes:
#   - all rules run in a container (needs --software-deployment-method apptainer)
#   - every rule records the node it ran on, the final file lists them
#   - plain strings instead of set/generator syntax in input/output
###########################

# Container for all rules. Alpine (busybox) provides echo, split, tr and uname.
# uname -n inside Apptainer returns the host's node name.
container: "docker://alpine:3.20"

hello_string = "Hello, world, my name is"
chunk_len = 6  # number of bytes per file chunk in rule 'split'
tmpfile = "hello-world.tmp"

with open("name.txt") as f:
    name = f.readline().strip()  # first line of name.txt

msg = f"{hello_string} {name}!"

# echo adds a newline, so the file has len(msg) + 1 bytes
n_files = (len(msg) + 1 + chunk_len - 1) // chunk_len
letters = "abcdefghijklmnopqrstuvwxyz"
chunks = [f"chunk_a{letter}" for letter in letters[:n_files]]


rule all:
    input:
        "hello-world.txt",


rule clean:
    shell:
        "rm -rf chunk_a* {tmpfile} hello-world.txt hosts"


rule helloworld:
    output:
        msg=tmpfile,
        host="hosts/helloworld.txt",
    shell:
        "echo '{msg}' > {output.msg} && "
        "echo \"helloworld: $(uname -n)\" > {output.host}"


rule split:
    input:
        tmpfile,
    output:
        chunks=chunks,
        host="hosts/split.txt",
    shell:
        "split -b {chunk_len} {input} chunk_ && "
        "echo \"split:      $(uname -n)\" > {output.host}"


rule toupper:
    input:
        chunks=chunks,
        hosts=["hosts/helloworld.txt", "hosts/split.txt"],
    output:
        "hello-world.txt",
    shell:
        "cat {input.chunks} | tr a-z A-Z > {output} && "
        "echo 'Ran on:' >> {output} && "
        "cat {input.hosts} >> {output} && "
        "echo \"toupper:    $(uname -n)\" >> {output}"
