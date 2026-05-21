package com.classschedule.repository;

import com.classschedule.entity.Notification;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface NotificationRepository extends JpaRepository<Notification, Long> {

    List<Notification> findByUserIdOrderByCreateTimeDesc(Long userId);

    List<Notification> findByUserIdAndEnabledTrue(Long userId);

    void deleteByUserIdAndCourseId(Long userId, Long courseId);
}
