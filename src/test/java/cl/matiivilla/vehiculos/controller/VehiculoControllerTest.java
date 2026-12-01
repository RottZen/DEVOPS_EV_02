package cl.matiivilla.vehiculos.controller;

import cl.matiivilla.vehiculos.dto.VehiculoRequest;
import cl.matiivilla.vehiculos.dto.VehiculoResponse;
import cl.matiivilla.vehiculos.service.VehiculoService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class VehiculoControllerTest {

    @Mock
    private VehiculoService vehiculoService;

    @InjectMocks
    private VehiculoController vehiculoController;

    private VehiculoRequest request;
    private VehiculoResponse response;

    @BeforeEach
    void setUp() {
        request = new VehiculoRequest();
        request.setPatente("ABCD12");
        request.setMarca("Toyota");
        request.setModelo("Yaris");
        request.setAnio(2020);
        request.setColor("Rojo");
        request.setTipo("Sedan");
        request.setDisponible(true);

        response = VehiculoResponse.builder()
                .id(1L)
                .patente("ABCD12")
                .marca("Toyota")
                .modelo("Yaris")
                .anio(2020)
                .color("Rojo")
                .tipo("Sedan")
                .disponible(true)
                .build();
    }

    @Test
    void findAll_devuelveListaDeVehiculos() {
        when(vehiculoService.findAll()).thenReturn(List.of(response));

        List<VehiculoResponse> resultado = vehiculoController.findAll();

        assertThat(resultado).hasSize(1);
        assertThat(resultado.get(0).getPatente()).isEqualTo("ABCD12");
        verify(vehiculoService).findAll();
    }

    @Test
    void findById_devuelveVehiculo() {
        when(vehiculoService.findById(1L)).thenReturn(response);

        VehiculoResponse resultado = vehiculoController.findById(1L);

        assertThat(resultado.getId()).isEqualTo(1L);
        verify(vehiculoService).findById(1L);
    }

    @Test
    void create_devuelveVehiculoCreado() {
        when(vehiculoService.create(request)).thenReturn(response);

        VehiculoResponse resultado = vehiculoController.create(request);

        assertThat(resultado.getPatente()).isEqualTo("ABCD12");
        verify(vehiculoService).create(request);
    }

    @Test
    void update_devuelveVehiculoActualizado() {
        when(vehiculoService.update(1L, request)).thenReturn(response);

        VehiculoResponse resultado = vehiculoController.update(1L, request);

        assertThat(resultado.getId()).isEqualTo(1L);
        verify(vehiculoService).update(1L, request);
    }

    @Test
    void delete_devuelveNoContent() {
        ResponseEntity<Void> resultado = vehiculoController.delete(1L);

        assertThat(resultado.getStatusCode()).isEqualTo(HttpStatus.NO_CONTENT);
        verify(vehiculoService).delete(1L);
    }
}
