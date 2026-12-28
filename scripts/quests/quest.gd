class_name Quest
extends Resource
## Opis jednego questa. Nowy quest to nowy plik w resources/quests/.

@export var id: StringName
@export var title: String
@export_multiline var description: String
## Opis i cel, gdy gra jeden gracz; puste i zero znaczą to samo co dla dwóch.
@export_multiline var solo_description: String
@export_range(0, 100) var solo_goal: int = 0
## Ile razy trzeba coś zrobić, np. zapalić pięć zniczy.
@export_range(1, 100) var goal: int = 1
## Doświadczenie za każdy krok i za ukończenie, dla obu graczy.
@export_range(0, 1000) var step_xp: int = 0
@export_range(0, 5000) var reward_xp: int = 50
## Monety dla każdego gracza: za krok i za ukończenie.
@export_range(0, 1000) var step_coins: int = 10
@export_range(0, 5000) var reward_coins: int = 50
@export var finish_text: String = "Quest ukończony!"
