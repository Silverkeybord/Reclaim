extends Resource
class_name AuthorisationLevel

## number of cubits to get this upgrade wont be used for a while
@export var cubits : int

## The required resources for this access
@export var requirments : Array[RequirementsTemplate]

## A sector that has to be beaten first, leave empty if there is none
@export var required_sector : WaveData

## The unlocks that getting this level will grant/upgrades
@export var unlocks : Array[UnlockTemplate]
