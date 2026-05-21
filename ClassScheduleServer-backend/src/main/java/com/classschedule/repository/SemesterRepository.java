package com.classschedule.repository;

import com.classschedule.entity.Semester;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.Optional;

public interface SemesterRepository extends JpaRepository<Semester, Long> {

    List<Semester> findByUserIdOrderByStartDateDesc(Long userId);

    Optional<Semester> findByIdAndUserId(Long id, Long userId);

    List<Semester> findByUserIdAndIsCurrentTrue(Long userId);

    Optional<Semester> findByUserIdAndName(Long userId, String name);
}
