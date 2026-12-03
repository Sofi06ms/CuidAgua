package com.cuidagua.api.colonia.repository;

import com.cuidagua.api.colonia.entity.Colonia;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface ColoniaRepository extends JpaRepository<Colonia, Integer> {

    Optional<Colonia> findByNombreIgnoreCase(String nombre);

    List<Colonia> findByZonaIdOrderByNombreAsc(Integer zonaId);

    List<Colonia> findAllByOrderByNombreAsc();
}
