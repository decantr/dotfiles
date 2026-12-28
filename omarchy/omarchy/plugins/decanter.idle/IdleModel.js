// Adds to the idle time and says what to do next.
// Starts over if something is keeping the machine awake, like a film, or if the
// status couldn't be read.
function advance(idleSeconds, step, blanked, status) {
  if (!status || status.enabled !== true) return { idleSeconds: 0, blank: false, suspend: false }

  var total = idleSeconds + step
  return {
    idleSeconds: total,
    blank: !blanked && status.displayOff > 0 && total >= status.displayOff,
    suspend: status.suspend > 0 && total >= status.suspend
  }
}

function parseStatus(line) {
  try {
    return JSON.parse(line)
  } catch (error) {
    return null
  }
}

if (typeof module !== "undefined") {
  module.exports = { advance: advance, parseStatus: parseStatus }
}
