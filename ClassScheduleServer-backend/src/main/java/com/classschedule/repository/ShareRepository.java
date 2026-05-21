package com.classschedule.repository;

import com.classschedule.entity.Share;
import org.springframework.data.jpa.repository.JpaRepository;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

public interface ShareRepository extends JpaRepository<Share, Long> {

    Optional<Share> findByCode(String code);

    boolean existsByCode(String code);

    List<Share> findByExpireTimeBefore(LocalDateTime time);
}
