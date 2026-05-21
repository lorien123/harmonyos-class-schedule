package com.classschedule.repository;

import com.classschedule.entity.Course;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface CourseRepository extends JpaRepository<Course, Long> {

    Optional<Course> findByIdAndUserId(Long id, Long userId);

    void deleteByIdAndUserId(Long id, Long userId);

    @Query("SELECT c FROM Course c WHERE c.userId = :userId AND c.semesterId = :semesterId")
    List<Course> findByUserIdAndSemesterId(@Param("userId") Long userId, @Param("semesterId") Long semesterId);

    @Query("SELECT c FROM Course c WHERE c.userId = :userId AND c.semesterId = :semesterId " +
           "AND c.startWeek <= :week AND c.endWeek >= :week")
    List<Course> findByUserIdAndSemesterIdAndWeek(@Param("userId") Long userId,
                                                   @Param("semesterId") Long semesterId,
                                                   @Param("week") Integer week);

    List<Course> findByUserIdAndIdIn(Long userId, List<Long> ids);

    List<Course> findByUserId(Long userId);

    void deleteByUserIdAndSemesterId(Long userId, Long semesterId);
}
