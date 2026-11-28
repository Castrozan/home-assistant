import home_assistant_entities


class TestAirConditionerEntityId:
    def test_names_the_configured_climate_entity(self):
        assert (
            home_assistant_entities.AIR_CONDITIONER_ENTITY_ID
            == "climate.123456789012345_climate"
        )


class TestAllLightEntityIds:
    def test_lists_every_configured_light_in_order(self):
        assert home_assistant_entities.ALL_LIGHT_ENTITY_IDS == [
            "light.office",
            "light.hallway",
            "light.garage",
            "light.porch",
        ]
