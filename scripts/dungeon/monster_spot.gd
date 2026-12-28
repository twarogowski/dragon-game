class_name MonsterSpot
extends Marker3D
## Tu stoi potwór, gdy gracze wchodzą do lochu.

@export var kind: MonsterKind
## Pojawia się tylko, gdy gra dwóch graczy.
@export var only_for_two: bool = false
