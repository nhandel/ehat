"""Helpers for dimensions with an `aggregation`, which are calculated from many rows. See `DimensionAggregation`."""

from __future__ import annotations

import logging
from collections import defaultdict
from dataclasses import dataclass
from typing import Dict, List, Mapping, Optional, Sequence, Tuple

from ehat_semantic_interfaces.protocols import Dimension, Entity, SemanticModel
from ehat_semantic_interfaces.type_enums import EntityType

logger = logging.getLogger(__name__)


@dataclass(frozen=True)
class AggregatedDimension:
    """A dimension with an `aggregation`, e.g. `is_gift` for each `order`, which is calculated from the tags.

    It belongs to the entity and not to a semantic model, so it can be used in every table that has the key of an order.
    """

    # The `name` of the entity, e.g. `customer` if the rows are linked to one with the role `buyer`.
    entity_name: str
    # Has the rows that the value is calculated from.
    semantic_model: SemanticModel
    dimension: Dimension


def find_aggregated_dimensions(semantic_models: Sequence[SemanticModel]) -> Tuple[AggregatedDimension, ...]:
    """Return all dimensions with an `aggregation`. Without a valid `per`, they're left out. See `AggregatedDimensionRule`."""
    return tuple(
        AggregatedDimension(entity_name=entity.name, semantic_model=semantic_model, dimension=dimension)
        for semantic_model in semantic_models
        for dimension in semantic_model.dimensions
        if dimension.aggregation is not None
        and (entity := find_foreign_entity(semantic_model, dimension.aggregation.per)) is not None
    )


def find_dimensions_of_entities(
    semantic_models: Sequence[SemanticModel],
) -> Mapping[Tuple[str, str], Sequence[Tuple[SemanticModel, Dimension]]]:
    """Return the dimensions by the names of their entity and the dimension, e.g. `(order, status)`.

    These are the values in the rows of a semantic model. `find_aggregated_dimensions` has the ones that are calculated.
    """
    names_to_dimensions: Dict[Tuple[str, str], List[Tuple[SemanticModel, Dimension]]] = defaultdict(list)
    for semantic_model in semantic_models:
        # A foreign entity isn't in the names of the semantic model's own dimensions, and only those can have a role.
        entity_names = {entity.name for entity in semantic_model.entities if entity.type is not EntityType.FOREIGN}
        if semantic_model.primary_entity is not None:
            entity_names.add(semantic_model.primary_entity)
        for dimension in semantic_model.dimensions:
            if dimension.aggregation is None:
                for entity_name in sorted(entity_names):
                    names_to_dimensions[(entity_name, dimension.name)].append((semantic_model, dimension))
    return names_to_dimensions


def find_foreign_entity(semantic_model: SemanticModel, entity_name: str) -> Optional[Entity]:
    """Return the foreign entity with this name in queries, which is the role if it has one."""
    for entity in semantic_model.entities:
        if entity.type is EntityType.FOREIGN and entity.reference.element_name == entity_name.lower():
            return entity
    return None


def find_row_key(semantic_model: SemanticModel) -> Optional[Entity]:
    """Return an entity that is different for each row, or None if the semantic model doesn't have one."""
    for entity_type in (EntityType.PRIMARY, EntityType.UNIQUE):
        for entity in semantic_model.entities:
            if entity.type is entity_type:
                return entity
    return None


def find_reason_for_many_versions(semantic_model: SemanticModel) -> Optional[str]:
    """Say why the rows that belong to an entity depend on a date or a partition, and not only on the entity."""
    if semantic_model.has_validity_dimensions:
        return "has rows that are only valid for a period"
    if any(dimension.is_partition for dimension in semantic_model.dimensions):
        return "has partitions"
    return None
