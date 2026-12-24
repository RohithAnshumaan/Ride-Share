package com.officemate.modules.auth.repository;

import com.officemate.modules.auth.entity.OTPRecord;
import org.springframework.data.repository.CrudRepository;
import org.springframework.stereotype.Repository;

/**
 * Redis repository for OTP storage and retrieval.
 * Uses Spring Data Redis for automatic CRUD operations with TTL support.
 * 
 * Note: Since 'key' is the @Id field in OTPRecord, use the inherited methods:
 * - findById(key) instead of findByKey(key)
 * - existsById(key) instead of existsByKey(key)
 * - deleteById(key) instead of deleteByKey(key)
 */
@Repository
public interface OTPRepository extends CrudRepository<OTPRecord, String> {
    // All necessary CRUD operations are inherited from CrudRepository
    // The @Id field 'key' is used as the identifier
}
