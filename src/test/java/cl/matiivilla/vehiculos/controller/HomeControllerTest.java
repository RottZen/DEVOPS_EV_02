package cl.matiivilla.vehiculos.controller;

import org.junit.jupiter.api.Test;

import java.util.Map;

import static org.assertj.core.api.Assertions.assertThat;

class HomeControllerTest {

    private final HomeController homeController = new HomeController();

    @Test
    void home_devuelveMensajeDeVersion() {
        Map<String, String> respuesta = homeController.home();

        assertThat(respuesta).containsEntry("mensaje", "Api-vehiculos, Version 1.0");
    }
}
