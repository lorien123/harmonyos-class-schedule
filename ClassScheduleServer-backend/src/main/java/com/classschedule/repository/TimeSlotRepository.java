package com.classschedule.repository;

import com.classschedule.entity.TimeSlot;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface TimeSlotRepository extends JpaRepository<TimeSlot, Long> {

    List<TimeSlot> findByUserIdOrderBySlotNumberAsc(Long userId);

    void deleteByUserId(Long userId);
}
