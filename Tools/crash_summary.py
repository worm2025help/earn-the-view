"""Prints exception, architecture and the faulting thread's top frames of a macOS .ips crash report."""
import json
import sys

text = open(sys.argv[1], errors="replace").read()
try:
    body = json.loads(text.split("\n", 1)[1])
    print("process:", body.get("procName"), "cpu:", body.get("cpuType"), "os:", body.get("osVersion", {}).get("train"))
    print("exception:", body.get("exception"))
    print("termination:", body.get("termination"))
    print("asi:", body.get("asi"))
    images = body.get("usedImages", [])

    def show(frames):
        for frame in frames[:30]:
            index = frame.get("imageIndex", -1)
            image = images[index].get("name") if 0 <= index < len(images) else "?"
            print(" ", image, frame.get("symbol", hex(frame.get("imageOffset", 0))), frame.get("symbolLocation", ""),
                  frame.get("sourceFile", ""), frame.get("sourceLine", ""))

    if body.get("lastExceptionBacktrace"):
        print("last exception backtrace:")
        show(body["lastExceptionBacktrace"])
    thread = body.get("faultingThread", 0)
    print("faulting thread", thread)
    show(body["threads"][thread]["frames"])
except Exception as error:
    print("could not parse the report:", error)
