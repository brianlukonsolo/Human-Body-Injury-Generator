const stages = [
  { name: 'Baseline', time: 0, movement: 1, aim: 1, stamina: .98, walk: true, sprint: true, triage: 'Minor', description: 'An uninjured game agent, ready to move.', note: 'Baseline: walking and sprinting are available.' },
  { name: 'Impact', time: 0, movement: .41, aim: .89, stamina: .58, walk: false, sprint: false, triage: 'Delayed', description: 'A seeded fictional collision changes the agent’s functional state.', note: 'Impact: movement is reduced and walking is unavailable.' },
  { name: 'Ten minutes later', time: 10, movement: .41, aim: .89, stamina: .57, walk: false, sprint: false, triage: 'Delayed', description: 'The simulation clock advances while the recorded injuries remain.', note: 'Elapsed: stamina changes as simulated time advances.' },
  { name: 'Stabilised', time: 10, movement: .59, aim: .91, stamina: .65, walk: true, sprint: false, triage: 'Minor', description: 'The scenario’s scripted splint and pressure-bandage operations improve gameplay function.', note: 'Stabilised: walking returns; sprinting remains unavailable.' },
  { name: 'Restored', time: 10, movement: .59, aim: .91, stamina: .65, walk: true, sprint: false, triage: 'Minor', description: 'A saved plain-table snapshot restores the same recorded gameplay state.', note: 'Restored: movement, aim and stamina match the stabilised snapshot.' },
];

function selectStage(index) {
  const stage = stages[index];
  document.querySelectorAll('[data-stage]').forEach(button => button.setAttribute('aria-pressed', String(Number(button.dataset.stage) === index)));
  document.querySelector('#stage-name').textContent = stage.name;
  document.querySelector('#stage-description').textContent = stage.description;
  document.querySelector('#stage-time').textContent = stage.time;
  for (const key of ['movement', 'aim', 'stamina']) {
    document.querySelector('#' + key).value = stage[key];
    document.querySelector('#' + key + '-value').textContent = stage[key].toFixed(2) + '×';
  }
  document.querySelector('#walking').textContent = stage.walk ? '✓ Can walk' : '× Cannot walk';
  document.querySelector('#sprinting').textContent = stage.sprint ? '✓ Can sprint' : '× Cannot sprint';
  document.querySelector('#triage').textContent = 'Game triage state: ' + stage.triage;
  document.querySelector('#replay-status').textContent = stage.note;
}
document.querySelectorAll('[data-stage]').forEach(button => button.addEventListener('click', () => selectStage(Number(button.dataset.stage))));
document.querySelector('#reset-replay').addEventListener('click', () => selectStage(0));
selectStage(0);
